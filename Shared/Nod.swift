import Foundation

struct Snapshot: Decodable {
    struct Line: Identifiable, Decodable {
        let id, role: String
        var text: String
        var turnId: String? = nil
        var streamId: String? = nil
        var approval: Approval? = nil
        var displayText: String? = nil
        var attachments: [Attachment]? = nil
    }
    struct Job: Identifiable, Decodable {
        let id, title, status: String
        var now: String? = nil
        var question: String? = nil
        var result: String? = nil
    }
    struct Turn: Decodable { let id, status: String; let source: String? }
    struct Activity: Decodable { let turnId: String; let title, step: String? }
    var turns: [Turn]? = nil
    var activity: [Activity]? = nil
    var threadId: String? = nil
    var chatClearedAt: String? = nil
    var messages: [Line]
    var tasks: [Job]?
    static var demo: Snapshot { Snapshot(messages: [
        Line(id: "1", role: "user", text: L("Wie weit ist der Reiseplan?", "How’s the trip planning going?")),
        Line(id: "2", role: "assistant", text: L("## Reiseplan\nDie **Route** steht.\n\n| Ort | Zug |\n| --- | --- |\n| Innsbruck | 09:14 |\n| Wien | 13:47 |\n\n```swift\nlet bereit = true\n```", "## Trip plan\nThe **route** is set.\n\n| City | Train |\n| --- | --- |\n| Innsbruck | 09:14 |\n| Vienna | 13:47 |\n\n```swift\nlet ready = true\n```"))
    ], tasks: [Job(id: "3", title: L("Zugverbindungen vergleichen", "Compare train connections"), status: "working")]) }
}

final class Nod: NSObject, URLSessionTaskDelegate {
    struct Session: Decodable {
        struct User: Decodable { let id: String }
        let user: User
    }
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }

    let root: URL
    private let token: String
    init(_ address: String, token: String) throws {
        guard let root = ServerAddress.url(address), !token.isEmpty,
              token.utf8.allSatisfy({ (33...126).contains($0) })
        else { throw URLError(.badURL) }
        self.root = root
        self.token = token
        super.init()
    }

    private func request(_ path: String, account: String? = nil, body: Data? = nil,
                         type: String = "application/json") -> URLRequest {
        var req = URLRequest(url: root.appending(path: path))
        req.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        req.setValue(account, forHTTPHeaderField: "X-nod-Account")
        if let body {
            req.httpMethod = "POST"
            req.httpBody = body
            req.setValue(type, forHTTPHeaderField: "Content-Type")
        }
        return req
    }

    private func session() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.urlCache = nil
        config.timeoutIntervalForResource = 120
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }

    private func fetch(_ req: URLRequest) async throws -> Data {
        let client = session()
        defer { client.invalidateAndCancel() }
        let (data, response) = try await client.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode)
        else { throw URLError(.badServerResponse) }
        return data
    }

    func login() async throws -> String {
        let data = try await fetch(request("api/session"))
        return try JSONDecoder().decode(Session.self, from: data).user.id
    }

    func read(_ account: String) async throws -> Snapshot {
        let data = try await fetch(request("api/state", account: account))
        var state = try JSONDecoder().decode(Snapshot.self, from: data)
        var ids = Set<String>()
        state.messages = state.messages.filter { ids.insert($0.id).inserted }
        return state
    }

    func download(_ file: Attachment, account: String) async throws -> URL {
        guard let id = UUID(uuidString: file.id), (0...attachmentLimit).contains(file.size)
        else { throw URLError(.dataLengthExceedsMaximum) }
        let client = session()
        defer { client.invalidateAndCancel() }
        let req = request("api/artifacts/" + id.uuidString.lowercased(), account: account)
        let (temp, response) = try await client.download(for: req)
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              try temp.resourceValues(forKeys: [.fileSizeKey]).fileSize == file.size
        else { throw URLError(.badServerResponse) }
        let dest = try temporaryFile(file.name)
        try FileManager.default.moveItem(at: temp, to: dest)
        return dest
    }

    func upload(_ file: LocalFile, account: String) async throws -> String {
        let boundary = UUID().uuidString
        let header = "--" + boundary + "\r\nContent-Disposition: form-data; name=\"file\"; filename=\"" +
            file.url.lastPathComponent + "\"\r\nContent-Type: " + file.mime + "\r\n\r\n"
        var body = Data(header.utf8)
        body.append(try Data(contentsOf: file.url))
        body.append(Data(("\r\n--" + boundary + "--\r\n").utf8))
        let data = try await fetch(request("api/uploads", account: account, body: body,
                                          type: "multipart/form-data; boundary=" + boundary))
        return try JSONDecoder().decode(Attachment.self, from: data).id
    }

    struct Outgoing: Encodable {
        let threadId: String
        let chatClearedAt: String?
        let clientMessageId: String
        let text: String
        let attachmentIds: [String]
        var replyToMessageId: String? = nil
        var approvalAnswer: Decision? = nil
    }

    func send(_ message: Outgoing, account: String) async throws {
        let body = try JSONEncoder().encode(message)
        _ = try await fetch(request("api/messages", account: account, body: body))
    }
}

struct FilePage: Decodable {
    struct Entry: Decodable, Identifiable {
        let id, title: String
        let artifact: Attachment
    }
    let artifacts: [Entry]
    let next: String?
}

extension Nod {
    func files(account: String, query: String, before: String?) async throws -> FilePage {
        var req = request("api/artifacts", account: account)
        var items = [URLQueryItem]()
        if !query.isEmpty { items.append(URLQueryItem(name: "q", value: String(query.prefix(200)))) }
        if let before { items.append(URLQueryItem(name: "before", value: before)) }
        if !items.isEmpty { req.url = root.appending(path: "api/artifacts").appending(queryItems: items) }
        let bytes = try await fetch(req)
        return try JSONDecoder().decode(FilePage.self, from: bytes)
    }

    func listen(account: String, receive: @MainActor (Event) -> Void) async throws {
        var req = request("api/events", account: account)
        req.url = root.appending(path: "api/events").appending(queryItems: [.init(name: "account", value: account)])
        req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        req.timeoutInterval = 40
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.timeoutIntervalForResource = 86400
        let client = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        defer { client.invalidateAndCancel() }
        try await withTaskCancellationHandler {
            let (bytes, response) = try await client.bytes(for: req)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  response.mimeType == "text/event-stream" else { throw URLError(.badServerResponse) }
            for try await line in bytes.lines {
                try Task.checkCancellation()
                if let event = Event.parse(line) { await receive(event) }
            }
        } onCancel: { client.invalidateAndCancel() }
    }
}

extension Snapshot {
    var running: Bool {
        turns?.contains { ["running","queued"].contains($0.status) && ($0.source == nil || $0.source == "user" || $0.source == "resume") } == true
    }
    var requests: [Line] { messages.filter { $0.approval?.state == "pending" } }
    func reconcile(_ live: inout LiveText) {
        let answers = messages.filter { $0.role == "assistant" }
        var saved = [String:[String]]()
        for row in answers {
            if let turn = row.turnId { saved[turn, default: []].append(row.text) }
        }
        let complete = (turns ?? []).filter { !["running","queued"].contains($0.status) }
        live.reconcile(streams: Set(answers.compactMap(\.streamId)),
                       completedTurns: Set(complete.map(\.id)), saved: saved)
    }
}

extension Nod {
    func tasks(_ account: String) async throws -> [Snapshot.Job] {
        let bytes = try await fetch(request("api/tasks", account: account))
        return try JSONDecoder().decode([Snapshot.Job].self, from: bytes)
    }

    func stop(_ job: Snapshot.Job, account: String) async throws {
        guard let id = UUID(uuidString: job.id) else { throw URLError(.badURL) }
        _ = try await fetch(request("api/tasks/" + id.uuidString.lowercased() + "/stop",
                                    account: account, body: Data("{}".utf8)))
    }

    func decide(_ row: Snapshot.Line, approve: Bool, state: Snapshot, account: String) async throws {
        let latest = try await read(account)
        guard let thread = state.threadId, latest.threadId == thread,
              latest.chatClearedAt == state.chatClearedAt,
              let proposal = row.approval, proposal.state == "pending",
              !approve || proposal.reviewable,
              latest.requests.contains(where: { $0.id == row.id && $0.approval == proposal && $0.text == row.text })
        else { throw URLError(.badServerResponse) }
        var message = Outgoing(threadId: thread, chatClearedAt: state.chatClearedAt,
                               clientMessageId: UUID().uuidString.lowercased(),
                               text: approve ? "Approve" : "Decline", attachmentIds: [])
        message.replyToMessageId = row.id
        message.approvalAnswer = Decision(approvalId: proposal.id, approved: approve)
        try await send(message, account: account)
    }

    func sendAudio(_ file: LocalFile, message: Outgoing, account: String) async throws {
        let boundary = UUID().uuidString
        var body = Data(("--" + boundary + "\r\nContent-Disposition: form-data; name=\"message\"\r\n\r\n").utf8)
        body.append(try JSONEncoder().encode(message))
        body.append(Data(("\r\n--" + boundary + "\r\nContent-Disposition: form-data; name=\"file\"; filename=\"voice.m4a\"\r\nContent-Type: audio/mp4\r\n\r\n").utf8))
        body.append(try Data(contentsOf: file.url))
        body.append(Data(("\r\n--" + boundary + "--\r\n").utf8))
        _ = try await fetch(request("api/messages/audio", account: account, body: body,
                                    type: "multipart/form-data; boundary=" + boundary))
    }
}
