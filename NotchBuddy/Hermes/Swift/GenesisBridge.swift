import Foundation
import SQLite3
import UIKit
import UserNotifications

/// Only the bundled desktop's main frame can reach this interface. No arbitrary SQL, paths or network access.
@MainActor
final class GenesisBridge {
    static let shared = GenesisBridge()
    var draft: String?
    private var generation: Task<String, Error>?
    private let store = HermesEngine.home.deletingLastPathComponent().appendingPathComponent("AXYON/Genesis", isDirectory: true)
    private func error(_ text: String) -> NSError {
        NSError(domain: "Genesis", code: 1, userInfo: [NSLocalizedDescriptionKey: text])
    }

    private func database(_ body: String?, expected: String) throws -> String {
        let fm = FileManager.default
        try fm.createDirectory(at: store, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        let path = store.appendingPathComponent("projects.sqlite").path
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        let failure = error("Não foi possível acessar os projetos. Confira o espaço disponível.")
        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK else { throw failure }
        func execute(_ sql: String) throws {
            guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else { throw failure }
        }
        try execute("CREATE TABLE IF NOT EXISTS workspace(id INTEGER PRIMARY KEY, version INTEGER NOT NULL, content TEXT NOT NULL)")
        try execute("BEGIN IMMEDIATE")
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(db, "SELECT version,content FROM workspace WHERE id=1", -1, &statement, nil) == SQLITE_OK else { throw failure }
        let rc = sqlite3_step(statement)
        guard rc == SQLITE_ROW || rc == SQLITE_DONE else { throw failure }
        let version = rc == SQLITE_ROW ? sqlite3_column_int64(statement, 0) : 0
        if let body {
            guard String(version) == expected else { throw error("O projeto mudou. Reabra o computador para carregar a versão atual.") }
            guard body.utf8.count <= 12_000_000, !body.utf8.contains(0),
                  let object = try JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any],
                  object["apps"] is [Any], object["flows"] is [Any] else { throw error("Dados inválidos ou limite de 12 MB atingido.") }
            sqlite3_finalize(statement)
            statement = nil
            guard sqlite3_prepare_v2(db, "INSERT OR REPLACE INTO workspace VALUES (1,?,?)", -1, &statement, nil) == SQLITE_OK,
                  sqlite3_bind_int64(statement, 1, version + 1) == SQLITE_OK else { throw failure }
            let result = body.withCString { pointer -> Int32 in
                guard sqlite3_bind_text(statement, 2, pointer, -1, nil) == SQLITE_OK else { return SQLITE_ERROR }
                let code = sqlite3_step(statement)
                sqlite3_reset(statement)
                sqlite3_clear_bindings(statement)
                return code
            }
            guard result == SQLITE_DONE else { throw failure }
            try execute("COMMIT")
            return String(version + 1)
        }
        var content = "null"
        if rc == SQLITE_ROW, let value = sqlite3_column_text(statement, 1) { content = String(cString: value) }
        sqlite3_reset(statement)
        try execute("COMMIT")
        return "{\"version\":\"\(version)\",\"data\":\(content)}"
    }

    func handle(_ fields: [String: String]) async throws -> String {
        let title = String((fields["title"] ?? "").prefix(160))
        let text = String((fields["text"] ?? "").prefix(16000))
        switch fields["op"] {
        case "load": return try database(nil, expected: "")
        case "commit": return try database(fields["json"] ?? "", expected: fields["version"] ?? "")
        case "context":
            var items = [[String: String]]()
            func add(_ title: String, _ text: String, _ ref: String) {
                if !text.isEmpty { items.append(["title": title, "text": String(text.prefix(3500)), "ref": ref]) }
            }
            switch fields["from"] {
            case "memory":
                for hit in await AXYONMemory.shared.search(text, limit: 8) {
                    let c = hit.chunk
                    add(c.title + " · " + c.date, c.text, c.key + " · p. \(c.page)")
                }
            case "room":
                for room in AXYONRooms.shared.rooms.prefix(40) {
                    let dimensions = String(format: "%.2f × %.2f × %.2f m", room.width, room.length, room.height)
                    let objects = room.objects.keys.sorted().map { "\($0) × \(room.objects[$0] ?? 0)" }.joined(separator: ", ")
                    add(room.name, "Medidas estimadas \(dimensions). Portas \(room.doors), janelas \(room.windows).\n\(objects)\n" +
                        room.markers.map(\.name).joined(separator: ", "), "RoomPlan · " + room.id)
                }
            case "voice":
                for t in AXYONEars.shared.transcripts.prefix(40) {
                    add(t.title + " · " + t.date.formatted(), t.text, "Áudio · " + t.id)
                }
            case "camera":
                let seen = AXYONEyes.shared.seen
                add("Última leitura", (seen.lines + seen.codes).joined(separator: "\n"), "Câmera · OCR")
            default: break
            }
            return String(decoding: try JSONEncoder().encode(items), as: UTF8.self)
        case "remember":
            await AXYONMemory.shared.note(text, title: title)
        case "hermes":
            guard draft == nil else { throw error("Já existe um rascunho. Volte ao chat para revisá-lo.") }
            draft = text
        case "ask":
            guard generation == nil else { throw error("O modelo está ocupado.") }
            let task = Task { @MainActor in
                try await AXYONLocalBrain.shared.linuxDraft(question: title + "\n" + String(text.prefix(1350)),
                    excerpt: fields["context"] ?? "", command: false)
            }
            generation = task
            defer { generation = nil }
            let answer = try await task.value
            if task.isCancelled { throw CancellationError() }
            return answer
        case "stop":
            if let generation { generation.cancel(); AXYONLocalBrain.shared.stop() }
        case "remind":
            guard let time = Double(fields["time"] ?? ""), time.isFinite, time > Date().timeIntervalSince1970 + 1 else {
                throw error("Escolha uma data futura.")
            }
            guard await axyonAskNotifications() else { throw error("Autorize notificações nos Ajustes.") }
            let content = UNMutableNotificationContent()
            content.title = "AXYON · Genesis"
            content.body = title
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, time - Date().timeIntervalSince1970), repeats: false)
            try await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "genesis." + (fields["id"] ?? UUID().uuidString), content: content, trigger: trigger))
        case "cancelReminder":
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["genesis." + (fields["id"] ?? "")])
        case "pdf":
            let document = pdf(title, text)
            guard let provider = CGDataProvider(data: document as CFData),
                  let reader = CGPDFDocument(provider), reader.numberOfPages > 0 else { throw error("Falha ao conferir o PDF.") }
            return document.base64EncodedString()
        case "device":
            let info = ProcessInfo.processInfo
            return "Memória física \(info.physicalMemory / 1_048_576) MiB · Estado térmico " +
                (["normal", "moderado", "elevado", "crítico"][min(3, max(0, info.thermalState.rawValue))]) +
                (info.isLowPowerModeEnabled ? " · Economia de energia" : "")
        default: throw error("Operação desconhecida.")
        }
        return "ok"
    }

    private func pdf(_ title: String, _ content: String) -> Data {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842))
        return renderer.pdfData { context in
            var page = 0
            var y: CGFloat = 0
            func begin() {
                context.beginPage()
                page += 1
                let head: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 13), .foregroundColor: UIColor(red: 0.27, green: 0.16, blue: 0.60, alpha: 1)]
                let caption = "AXYON    /    GENESIS                                             " + Date().formatted(date: .numeric, time: .omitted) + "    ·    \(page)"
                (caption as NSString).draw(at: CGPoint(x: 42, y: 38), withAttributes: head)
                (title as NSString).draw(in: CGRect(x: 42, y: 69, width: 510, height: 62), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 22), .foregroundColor: UIColor.black])
                y = 145
            }
            begin()
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 13), .foregroundColor: UIColor.black]
            for line in content.components(separatedBy: "\n") {
                var part = ""
                func draw() {
                    if y > 780 { begin() }
                    (part as NSString).draw(at: CGPoint(x: 42, y: y), withAttributes: attrs)
                    y += 19
                    part = ""
                }
                for c in line {
                    if ((part + String(c)) as NSString).size(withAttributes: attrs).width > 505 { draw() }
                    part.append(c)
                }
                draw()
            }
        }
    }
}
