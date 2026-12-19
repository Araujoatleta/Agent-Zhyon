import SwiftUI
import UniformTypeIdentifiers
import WebKit

/// One Linux guest at a time. It only sees the emulated 9p tree, never a native path.
/// The web browser below has a separate process context and no message handlers.
@MainActor
@Observable
final class AXYONLinux: NSObject, WKScriptMessageHandlerWithReply, WKNavigationDelegate {
    static let shared = AXYONLinux()
    struct Request: Identifiable {
        let id = UUID()
        let command: String
        let turn: String
    }
    struct Export: Identifiable {
        let id = UUID()
        let file: URL
    }

    private(set) var pending: Request?
    private(set) var ready = false
    private(set) var running = false
    private(set) var result: String?
    private(set) var web: WKWebView?
    var problem: String?
    var importing = false
    var exporting: Export?
    @ObservationIgnored private var decision: CheckedContinuation<Data, Never>?
    @ObservationIgnored private var timeout: Task<Void, Never>?
    @ObservationIgnored private var modelTask: Task<Void, Never>?
    @ObservationIgnored private var diskLoaded = false
    @ObservationIgnored private var response = Data()
    private let disk = HermesEngine.home.deletingLastPathComponent()
        .appendingPathComponent("AXYON/Linux", isDirectory: true).appendingPathComponent("workspace-v1.json")
    private var document: URL? {
        Bundle.main.url(forResource: "desktop", withExtension: "html", subdirectory: "LinuxDesktop")
    }
    private var backup: URL { disk.deletingLastPathComponent().appendingPathComponent("before-task.json") }
    private var journal: URL { disk.deletingLastPathComponent().appendingPathComponent("last-task.json") }

    private var openGenesis = false
    func open(genesis: Bool = false) {
        openGenesis = genesis
        if web != nil {
            resume()
            if genesis { call("linux.enter()") }
            else if pending == nil { call("linux.leave()") }
            return
        }
        guard let document else { problem = "Linux não está incluído nesta versão."; return }
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "linux")
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = self
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.isOpaque = false
        view.backgroundColor = .clear
        web = view
        view.loadFileURL(document, allowingReadAccessTo: document.deletingLastPathComponent())
    }

    func shutDown() {
        cancelRequest()
        stopModel()
        web?.configuration.userContentController.removeScriptMessageHandler(forName: "linux", contentWorld: .page)
        web?.stopLoading()
        web = nil
        ready = false
        diskLoaded = false
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        guard web === webView else { return }
        shutDown()
        problem = "O iOS encerrou a máquina. Abra novamente para recuperar /mnt."
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        let url = action.request.url
        let local = action.targetFrame?.isMainFrame == true && url?.isFileURL == true &&
            url?.standardizedFileURL == document?.standardizedFileURL
        let preview = action.targetFrame?.isMainFrame == false && url?.scheme == "about"
        decisionHandler(local || preview ? .allow : .cancel)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        problem = error.localizedDescription
    }

    /// Inputs always go through the WebKit argument serializer, including commands and workspace contents.
    private func call(_ body: String, _ args: [String: Any] = [:]) {
        web?.callAsyncJavaScript(body, arguments: args, in: nil, in: .page) { [weak self] result in
            if case .failure(let error) = result { self?.problem = error.localizedDescription }
        }
    }

    func resume() {
        if ready { call("linux.resume()"); updateModel() }
    }

    func suspend() {
        if ready { call("return linux.suspend()") }
    }

    func updateModel() {
        let brain = AXYONLocalBrain.shared
        call("linux.model(name)", ["name": brain.canThink ? brain.engine : ""])
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage,
                               replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void) {
        guard message.webView === web, message.frameInfo.isMainFrame, message.frameInfo.request.url?.isFileURL == true,
              let body = message.body as? [String: Any], let kind = body["kind"] as? String else {
            replyHandler(nil, "Origem inválida."); return
        }
        let value = body["value"] as? String ?? ""
        let fields = body["value"] as? [String: String] ?? [:]
        do {
            switch kind {
            case "loaded":
                ready = false
                diskLoaded = false
                try FileManager.default.createDirectory(at: disk.deletingLastPathComponent(), withIntermediateDirectories: true)
                let json = FileManager.default.fileExists(atPath: disk.path) ? try String(contentsOf: disk, encoding: .utf8) : "[]"
                try validate(json)
                diskLoaded = true
                let stamp = (try? backup.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)?.timeIntervalSince1970 ?? 0
                let job = (try? String(contentsOf: journal, encoding: .utf8)) ?? ""
                call("linux.history(job, stamp)", ["job": job, "stamp": stamp * 1000])
                call("linux.launch(snapshot)", ["snapshot": json])
                updateModel()
                if openGenesis { call("linux.enter()") }
            case "genesis":
                guard pending == nil, diskLoaded else { throw CocoaError(.fileReadNoPermission) }
                Task { @MainActor in
                    do {
                        let reply = try await GenesisBridge.shared.handle(fields)
                        replyHandler(reply, nil)
                    } catch { replyHandler(nil, error.localizedDescription) }
                }
                return
            case "journal":
                guard diskLoaded, value.utf8.count <= 512_000 else { throw CocoaError(.fileWriteOutOfSpace) }
                try Data(value.utf8).write(to: journal, options: [.atomic, .completeFileProtection])
            case "checkpoint", "restore":
                guard ready, diskLoaded, kind != "restore" || pending == nil else { throw CocoaError(.fileReadNoPermission) }
                let source = kind == "checkpoint" ? disk : backup
                let target = kind == "checkpoint" ? backup : disk
                let json = try String(contentsOf: source, encoding: .utf8)
                try validate(json)
                try Data(json.utf8).write(to: target, options: [.atomic, .completeFileProtection])
                if kind == "restore" { diskLoaded = false; ready = false }
            case "save":
                guard diskLoaded else { throw CocoaError(.fileReadCorruptFile) }
                try validate(value)
                try Data(value.utf8).write(to: disk, options: [.atomic, .completeFileProtection])
            case "ready":
                ready = true
                #if targetEnvironment(simulator)
                if AXYONTestScreen.base == "core-linux" { verifyInSimulator() }
                #endif
            case "import":
                if pending == nil { importing = true }
            case "export":
                guard pending == nil, let name = fields["name"], name == (name as NSString).lastPathComponent,
                      !name.isEmpty, !name.hasPrefix("."), !name.contains("/"), !name.contains("\\"),
                      let encoded = fields["data"], encoded.utf8.count < 5_600_000,
                      let bytes = Data(base64Encoded: encoded), bytes.count <= 4_194_304 else {
                    throw CocoaError(.fileWriteInvalidFileName)
                }
                let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let file = folder.appendingPathComponent(name)
                try bytes.write(to: file, options: [.atomic, .completeFileProtection])
                exporting = Export(file: file)
            case "ask":
                draft(fields)
            case "cancel":
                stopModel()
            default:
                replyHandler(nil, "Ação desconhecida."); return
            }
            replyHandler(true, nil)
        } catch {
            problem = error.localizedDescription
            replyHandler(nil, error.localizedDescription)
        }
    }

    private func validate(_ json: String) throws {
        guard json.utf8.count < 17_500_000,
              let entries = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [[String: Any]],
              entries.count <= 512 else { throw CocoaError(.fileReadCorruptFile) }
        for entry in entries {
            guard let path = entry["name"] as? String, !path.hasPrefix("/"),
                  !path.split(separator: "/").contains(".."),
                  entry["dir"] as? Bool == true || entry["data"] is String else { throw CocoaError(.fileReadCorruptFile) }
        }
    }

    func bring(_ name: String, data: Data, completion: (@MainActor (String?) -> Void)? = nil) {
        guard ready, let web, data.count <= 4_194_304 else {
            let reason = "Aguarde o Linux e use um arquivo de até 4 MiB."
            if let completion { completion(reason) } else { problem = reason }
            return
        }
        web.callAsyncJavaScript("return await linux.receive(name, contents)",
            arguments: ["name": name, "contents": data.base64EncodedString()], in: nil, in: .page) { [weak self] result in
            switch result {
            case .success: completion?(nil)
            case .failure(let error):
                if let completion { completion(error.localizedDescription) } else { self?.problem = error.localizedDescription }
            }
        }
    }

    func importFile(_ url: URL) {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        do {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let data = try handle.read(upToCount: 4_194_305) ?? Data()
            bring(url.lastPathComponent, data: data)
        } catch { problem = error.localizedDescription }
    }

    private func draft(_ fields: [String: String]) {
        guard modelTask == nil else {
            call("linux.reply('Aguarde o modelo local.', false, token, true)", ["token": fields["token"] ?? ""])
            return
        }
        let command = fields["mode"] == "command"
        let step = fields["mode"] == "step"
        let token = fields["token"] ?? ""
        let source = web
        modelTask = Task {
            defer { modelTask = nil }
            do {
                let text = try await AXYONLocalBrain.shared.linuxDraft(question: fields["question"] ?? "",
                                                                     excerpt: fields["context"] ?? "", command: command, step: step)
                try Task.checkCancellation()
                guard web === source else { return }
                call("linux.reply(text, command, token, false)", ["text": text, "command": command, "token": token])
            } catch {
                guard web === source else { return }
                call("linux.reply(text, false, token, true)", ["text": Task.isCancelled ? "Interrompido." : error.localizedDescription, "token": token])
            }
        }
    }

    private func stopModel() {
        if let modelTask { modelTask.cancel(); AXYONLocalBrain.shared.stop() }
    }

    // Approval and output release are distinct. A scheduled job cannot consent on behalf of its owner.
    func propose(_ command: String) async -> Data {
        guard let turn = HermesEngine.shared.answering, UIApplication.shared.applicationState == .active,
              pending == nil, !command.isEmpty, command.unicodeScalars.count <= 4096,
              !command.unicodeScalars.contains(where: { ($0.value < 32 && $0.value != 10 && $0.value != 9)
                  || (0x202A...0x202E).contains($0.value) || (0x2066...0x2069).contains($0.value) }) else {
            return HermesArms.data(["error": "Linux needs an active chat, one valid command and explicit approval."])
        }
        let request = Request(command: command, turn: turn)
        return await withCheckedContinuation { continuation in
            decision = continuation
            pending = request
            timeout = Task {
                try? await Task.sleep(for: .seconds(105))
                if !Task.isCancelled, pending?.id == request.id { cancelRequest() }
            }
        }
    }

    func execute(_ request: Request) {
        guard let web, ready, !running, result == nil, pending?.id == request.id,
              HermesEngine.shared.answering == request.turn, UIApplication.shared.applicationState == .active else { return }
        running = true
        web.callAsyncJavaScript("linux.resume(); return await linux.protectedRun(script)", arguments: ["script": request.command],
                                in: nil, in: .page) { [weak self] reply in
            guard let self, self.pending?.id == request.id else { return }
            self.running = false
            switch reply {
            case .success(let value):
                guard let dict = value as? [String: Any], let code = dict["code"] as? Int else {
                    self.result = (value as? [String: Any])?["error"] as? String ?? "Sem resultado."
                    self.response = HermesArms.data(["error": self.result ?? "Failed"])
                    return
                }
                let text = String((dict["output"] as? String ?? "").prefix(6000))
                let warning = dict["warning"] as? String ?? ""
                self.response = HermesArms.data(["exitCode": code, "output": text, "warning": warning])
                self.result = "Saída \(code)\n" + text + (warning.isEmpty ? "" : "\n" + warning)
            case .failure(let error):
                self.result = error.localizedDescription
                self.response = HermesArms.data(["error": error.localizedDescription])
            }
        }
    }

    func finish(_ id: UUID, share: Bool) {
        guard pending?.id == id else { return }
        let value = share && result != nil ? response : HermesArms.data(["error": "Approval denied, expired or output withheld. Do not retry."])
        if running { call("linux.stop()") }
        timeout?.cancel()
        timeout = nil
        let reply = decision
        decision = nil
        pending = nil
        result = nil
        running = false
        response = Data()
        reply?.resume(returning: value)
    }

    func cancelRequest() {
        if let id = pending?.id { finish(id, share: false) }
    }

    #if targetEnvironment(simulator)
    private func verifyInSimulator() {
        let js = """
        const res = await linux.run("mkdir -p projeto; echo 'AXYON' > projeto/teste.txt; cat projeto/teste.txt; lua -e 'print(6*7)'");
        if (res.code || !res.output.includes("AXYON") || !res.output.includes("42") || res.warning) throw Error("Linux smoke test failed");
        const scripts = await linux.run("micropython -c 'print(8*8)' && qjs -e 'console.log(9*9)'");
        if (scripts.code || !scripts.output.includes("64") || !scripts.output.includes("81") || scripts.warning) throw Error("Runtime smoke test failed");
        return res.output + " | " + scripts.output;
        """
        web?.callAsyncJavaScript(js, arguments: [:], in: nil, in: .page) { [weak self] value in
            guard case .success(let output) = value, let text = output as? String else {
                self?.problem = "Falha no teste do Linux."; return
            }
            let dir = FileManager.default.temporaryDirectory
            try? Data(text.utf8).write(to: dir.appendingPathComponent("axyon-linux-ok"), options: .atomic)
            Task { @MainActor in
                guard let web = self?.web else { return }
                let steps = [
                    ("preview", "await linux.report(); return !document.getElementById('preview').hidden"),
                    ("files", "return linux.page('files')"),
                    ("editor", "document.querySelector('#list button').click(); return !document.getElementById('edit').hidden"),
                    ("tasks", "return linux.page('tasks')"),
                    ("result", """
                    const el = id => document.getElementById(id);
                    el('sales').click();
                    await el('approve').onclick();
                    if (!el('script').value.includes('io.lines')) return false;
                    await el('approve').onclick();
                    el('taskPane').scrollTop = 0;
                    return el('steps').innerText.includes("107") && !el('restore').disabled;
                    """),
                    ("chart", """
                    const item = [...document.querySelectorAll('.artifact')].find(b => b.textContent.endsWith('/totais.csv'));
                    if (!item) return false;
                    item.click();
                    return [...document.querySelectorAll('.barLine strong')].map(n => n.textContent).join() === '107,54,35';
                    """),
                    ("genesis", """
                    linux.enter();
                    for(let i=0;i<120 && !document.getElementById('gCreate');i++) await new Promise(r=>setTimeout(r,100));
                    return !!document.getElementById('gCreate');
                    """),
                    ("builder", """
                    await document.getElementById('gCreate').onclick();
                    document.getElementById('gGoal').value='Organizar visitas e orçamentos de climatização';
                    return document.querySelectorAll('#gBody option').length===30;
                    """),
                    ("field", """
                    const el=id=>document.getElementById(id);
                    await el('gBuild').onclick();
                    await el('gNew').onclick();
                    el('gValue0').value='Ateliê Aurora';
                    el('gValue1').value='Split 12.000 BTU';
                    el('gNotes').value='Nota interna de teste';
                    el('gCost').value='170,50';
                    document.querySelector('.gDesc').value='Higienização';
                    document.querySelector('.gQty').value='2';
                    document.querySelector('.gPrice').value='250,50';
                    await el('gSubmit').onclick();
                    await el('gAdvance').onclick();
                    const saved=JSON.parse(await window.webkit.messageHandlers.linux.postMessage({kind:'genesis',value:{op:'load'}}));
                    return saved.data.apps[0].rows[0].stage===1 && el('gBody').innerText.includes('330,50');
                    """),
                    ("proposal", """
                    await document.getElementById('gProposal').onclick();
                    const text=document.getElementById('gDocument').value;
                    const pdf=await window.webkit.messageHandlers.linux.postMessage({kind:'genesis',value:{op:'pdf',title:'Proposta',text}});
                    return text.includes('501,00') && !text.includes('170,50') && !text.includes('Nota interna') && pdf.startsWith('JVBER');
                    """),
                    ("forecast", """
                    await document.querySelector('#gBody .gBack').onclick();
                    await document.getElementById('gScenario').onclick();
                    return document.querySelector('.gChart').innerText.includes('31.728,00');
                    """),
                    ("lab", """
                    document.getElementById('gHome').click();
                    await document.getElementById('gLab').onclick();
                    return !!document.getElementById('gDiscount');
                    """),
                    ("tool", """
                    await document.getElementById('gDiscount').onclick();
                    return document.getElementById('gCode').value.includes('float');
                    """)
                ]
                for (name, script) in steps {
                    let trigger = dir.appendingPathComponent("axyon-show-" + name)
                    for _ in 0..<180 {
                        if FileManager.default.fileExists(atPath: trigger.path) { break }
                        try? await Task.sleep(for: .milliseconds(500))
                    }
                    guard FileManager.default.fileExists(atPath: trigger.path) else { return }
                    do {
                        let shown: Bool = await withCheckedContinuation { reply in
                            web.callAsyncJavaScript(script, arguments: [:], in: nil, in: .page) { value in
                                reply.resume(returning: (try? value.get() as? Bool) == true)
                            }
                        }
                        guard shown else { return }
                        try Data("ok".utf8).write(to: dir.appendingPathComponent("axyon-shown-" + name), options: .atomic)
                    } catch { self?.problem = error.localizedDescription; return }
                }
            }
        }
    }
    #endif
}
