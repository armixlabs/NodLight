import Foundation

struct Event: Decodable {
    let type: String
    let threadId, turnId, streamId, text: String?
    let done: Bool?

    static func parse(_ line: String) -> Event? {
        guard line.hasPrefix("data:") else { return nil }
        return try? JSONDecoder().decode(Event.self, from: Data(line.dropFirst(5).utf8))
    }
}

struct LiveText {
    private(set) var parts = [String: String]()
    private var finished = Set<String>()
    private var owners = [String:String]()
    private var order = [String]()
    var text: String { order.compactMap { parts[$0] }.last ?? "" }

    mutating func close(_ key: String) {
        finished.insert(key)
        parts[key] = nil
        owners[key] = nil
        order.removeAll { $0 == key }
    }

    mutating func reconcile(streams: Set<String>, completedTurns: Set<String>, saved: [String:[String]]) {
        for id in streams { close(id) }
        for key in order {
            guard let turn = owners[key], let preview = parts[key] else { continue }
            if completedTurns.contains(turn) || saved[turn]?.contains(where: { $0 == preview || $0.hasPrefix(preview) }) == true {
                close(key)
            }
        }
        if finished.count > 1024 { finished = streams }
    }

    mutating func receive(_ event: Event, thread: String?) {
        guard event.type == "delta", let turn = event.turnId,
              let thread, thread == event.threadId else { return }
        let key = event.streamId ?? "turn:" + turn
        if event.done == true {
            close(key)
        } else if !finished.contains(key), let fragment = event.text, !fragment.isEmpty {
            if owners[key] == nil { order.append(key); owners[key] = turn }
            guard owners[key] == turn else { return }
            parts[key, default: ""] += fragment
        }
    }
}
