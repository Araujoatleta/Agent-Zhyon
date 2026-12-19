import SwiftUI
import WebKit
import UniformTypeIdentifiers

struct AXYONLinuxView: View {
    var request: AXYONLinux.Request? = nil
    var genesis = false
    private let machine = AXYONLinux.shared
    @Environment(\.axyonBarRoom) private var barRoom
    @Environment(\.scenePhase) private var phase
    @State private var browser = false

    var body: some View {
        @Bindable var vm = machine
        VStack(spacing: 0) {
            if let web = vm.web {
                LinuxViewport(web: web).allowsHitTesting(request == nil)
            } else {
                Button("Abrir computador") { vm.open(genesis: genesis) }.frame(maxHeight: .infinity)
            }
            if let request {
                VStack(alignment: .leading, spacing: 12) {
                    Text(vm.result == nil ? "Hermes quer executar no Linux" : "Compartilhar com o modelo do Hermes?")
                        .font(.headline)
                    ScrollView {
                        Text(verbatim: vm.result ?? request.command)
                            .font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }.frame(maxHeight: 180)
                    Text(vm.result == nil ? "O comando pode alterar e apagar arquivos em /mnt." :
                            "O provedor configurado no chat poderá receber esta saída.").font(.footnote)
                    HStack {
                        Button(vm.running ? "Parar" : "Recusar", role: .cancel) { vm.finish(request.id, share: false) }
                        Spacer()
                        if vm.result != nil {
                            Button("Enviar saída") { vm.finish(request.id, share: true) }
                        } else {
                            Button(vm.running ? "Executando…" : "Executar") { vm.execute(request) }
                                .disabled(!vm.ready || vm.running)
                        }
                    }.buttonStyle(.bordered)
                }.padding().background(.regularMaterial)
            }
        }
        .padding(.bottom, request == nil ? barRoom : 0)
        .navigationTitle("Computador").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if request == nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Navegador", systemImage: "globe") { browser = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        NavigationLink("Cérebro local") { AXYONLocalBrainView() }
                        NavigationLink("Leitura pela câmera") { AXYONEyesView() }
                        NavigationLink("Gravações e transcrições") { AXYONEarsView() }
                        NavigationLink("Ambientes 3D") { AXYONRoomsView() }
                        NavigationLink("Casa e rotinas") { AXYONHouseView() }
                        NavigationLink("Memória") { AXYONMemoryView() }
                        Button("Desligar Linux", role: .destructive) { vm.shutDown() }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
            }
        }
        .onAppear { vm.open(genesis: genesis) }
        .onDisappear {
            if let request { vm.finish(request.id, share: false) }
            vm.suspend()
        }
        .onChange(of: phase) { _, state in
            if state == .active { vm.resume() } else { vm.suspend() }
        }
        .sheet(isPresented: $browser) { LinuxBrowser() }
        .fileImporter(isPresented: $vm.importing, allowedContentTypes: [.data]) { selection in
            do { vm.importFile(try selection.get()) }
            catch { vm.problem = error.localizedDescription }
        }
        .sheet(item: $vm.exporting) { item in
            LinuxShare(file: item.file)
        }
        .alert("Linux", isPresented: Binding(get: { vm.problem != nil }, set: { if !$0 { vm.problem = nil } })) {
            Button("OK") { vm.problem = nil }
        } message: { Text(vm.problem ?? "") }
    }
}

private struct LinuxShare: UIViewControllerRepresentable {
    let file: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, _, _, _ in
            try? FileManager.default.removeItem(at: file)
        }
        return sheet
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

private struct LinuxViewport: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context: Context) -> WKWebView {
        web.uiDelegate = context.coordinator
        return web
    }
    func updateUIView(_ view: WKWebView, context: Context) {}
    func makeCoordinator() -> Dialog { Dialog() }
    final class Dialog: NSObject, WKUIDelegate {
        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (Bool) -> Void) {
            guard frame.isMainFrame, let root = webView.window?.rootViewController else { completionHandler(false); return }
            var host = root
            while let presented = host.presentedViewController { host = presented }
            let alert = UIAlertController(title: "Linux", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "Confirmar", style: .destructive) { _ in completionHandler(true) })
            host.present(alert, animated: true)
        }
    }
}

// No native script handlers or access to the guest in this separate browser.
@MainActor @Observable
private final class LinuxWebSession: NSObject, WKNavigationDelegate {
    let view: WKWebView
    var address = ""
    var error: String?
    var question = ""
    var response = ""
    var reading = false
    var source = ""
    var links: [URL] = []
    private var pageID = UUID()
    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        view = WKWebView(frame: .zero, configuration: config)
        super.init()
        view.navigationDelegate = self
        view.allowsBackForwardNavigationGestures = true
    }
    func go() {
        let input = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return }
        var search = URLComponents(string: "https://www.google.com/search")
        search?.queryItems = [URLQueryItem(name: "q", value: input)]
        let direct = input.contains(".") && !input.contains(" ")
        let url = direct ? URL(string: input.contains("://") ? input : "https://" + input) : search?.url
        guard let url, url.scheme == "https", url.host != nil else { error = "Use um endereço HTTPS."; return }
        error = nil
        view.load(URLRequest(url: url))
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        guard action.request.url?.scheme == "https" else { decisionHandler(.cancel); return }
        if action.targetFrame == nil { webView.load(action.request); decisionHandler(.cancel); return }
        decisionHandler(.allow)
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        address = webView.url?.absoluteString ?? ""
        response = ""
        source = ""
        error = nil
        links = []
        pageID = UUID()
    }
    func inspectLinks() {
        let id = pageID
        let js = """
        return [...new Set(Array.from(document.links).filter(a=>a.innerText.trim() && a.protocol==='https:' &&
            !a.username && !a.password && a.href.length<2000).map(a=>a.href))].slice(0,50);
        """
        view.callAsyncJavaScript(js, arguments: [:], in: nil, in: .defaultClient) { [weak self] result in
            guard let self, id == self.pageID else { return }
            let urls = (try? result.get() as? [String]) ?? []
            self.links = urls.compactMap { URL(string: $0) }.filter { $0.scheme == "https" }
            if self.links.isEmpty { self.error = "Nenhum link HTTPS com texto nesta página." }
        }
    }

    func readPage(save: Bool) {
        guard !reading, let site = view.url, site.scheme == "https" else { error = "Abra uma página HTTPS."; return }
        let id = pageID
        let asked = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let js = """
        const clean = new URL(location.href);
        clean.hash=''; clean.search=''; clean.username=''; clean.password='';
        const text=(document.querySelector('article') || document.querySelector('main') || document.body).innerText;
        return clean.href+'\\n'+document.title.slice(0,250)+'\\n\\n'+text.slice(0,120000);
        """
        error = nil
        reading = true
        view.callAsyncJavaScript(js, arguments: [:], in: nil, in: .defaultClient) { [weak self] result in
            guard let self else { return }
            guard id == self.pageID, let text = try? result.get() as? String, !text.isEmpty else {
                self.reading = false
                self.error = "Não foi possível ler a página."
                return
            }
            if save {
                AXYONLinux.shared.bring("web-\(UUID().uuidString.prefix(8)).txt", data: Data(text.utf8)) { message in
                    self.reading = false
                    self.error = message
                    self.response = message == nil ? "Página salva em Arquivos. Você pode abrir outras páginas e comparar os textos salvos." : ""
                    self.source = ""
                }
                return
            }
            Task { @MainActor in
                defer { self.reading = false }
                do {
                    let answer = try await AXYONLocalBrain.shared.linuxDraft(
                        question: asked.isEmpty ? "Resuma o trecho, destaque os fatos e o que falta verificar." : asked,
                        excerpt: text, command: false)
                    guard id == self.pageID else { return }
                    self.response = answer
                    self.source = String(text.prefix { $0 != "\n" })
                } catch {
                    self.error = error.localizedDescription
                }
            }
        }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { self.error = error.localizedDescription }
    }
}

private struct LinuxBrowser: View {
    @Environment(\.dismiss) private var dismiss
    @State private var session = LinuxWebSession()
    @State private var readingPanel = false
    var body: some View {
        NavigationStack {
            VStack {
                TextField("Pesquisar no Google ou abrir HTTPS", text: $session.address)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().submitLabel(.go)
                    .onSubmit { session.go() }.textFieldStyle(.roundedBorder).padding(.horizontal)
                if let error = session.error { Text(error).font(.footnote).foregroundStyle(.red) }
                LinuxViewport(web: session.view)
                HStack {
                    Button("Voltar", systemImage: "chevron.left") { session.view.goBack() }
                    Button("Avançar", systemImage: "chevron.right") { session.view.goForward() }
                    Spacer()
                    Button("Pesquisar na página", systemImage: "text.magnifyingglass") {
                        session.inspectLinks()
                        readingPanel = true
                    }
                    Button { session.readPage(save: true); readingPanel = true }
                    label: { Label("Salvar texto", systemImage: "square.and.arrow.down").labelStyle(.titleAndIcon) }
                    .disabled(!AXYONLinux.shared.ready || session.reading)
                }.labelStyle(.iconOnly).padding()
            }
            .navigationTitle("Navegador").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Fechar") { dismiss() } }
            .sheet(isPresented: $readingPanel) {
                NavigationStack {
                    List {
                        Section("Leitura local · trecho inicial de até 3.800 caracteres") {
                            TextField("Pergunte sobre esta página", text: $session.question, axis: .vertical)
                            Button("Analisar com IA local") { session.readPage(save: false) }
                                .disabled(session.reading || !AXYONLocalBrain.shared.canThink)
                            if !AXYONLocalBrain.shared.canThink { Text("Selecione um modelo em Cérebro local.").font(.footnote) }
                            if session.reading { ProgressView() }
                            if let error = session.error { Text(error).foregroundStyle(.red) }
                            if !session.response.isEmpty {
                                Text(session.response).textSelection(.enabled)
                                if !session.source.isEmpty {
                                    Button("Salvar análise com a fonte") {
                                        let note = session.source + "\nAnálise local\n\n" + session.response
                                        AXYONLinux.shared.bring("analise-\(UUID().uuidString.prefix(8)).txt", data: Data(note.utf8)) { message in
                                            session.error = message
                                            if message == nil { readingPanel = false }
                                        }
                                    }.disabled(!AXYONLinux.shared.ready)
                                }
                            }
                        }
                        Section("Links da página") {
                            ForEach(session.links, id: \.self) { link in
                                Button {
                                    readingPanel = false
                                    session.view.load(URLRequest(url: link))
                                } label: {
                                    VStack(alignment: .leading) {
                                        Text(link.host ?? "").bold()
                                        Text(link.path).font(.caption).lineLimit(2)
                                    }
                                }
                            }
                        }
                    }
                    .navigationTitle("Pesquisar")
                    .toolbar { Button("Voltar") { readingPanel = false } }
                }
            }
        }
    }
}
