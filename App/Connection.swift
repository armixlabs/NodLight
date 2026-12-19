import SwiftUI
import Network

final class Connection: ObservableObject {
    @Published var revision = UUID()
    private let monitor = NWPathMonitor()
    init() {
        monitor.pathUpdateHandler = { [weak self] _ in
            DispatchQueue.main.async { [weak self] in self?.revision = UUID() }
        }
        monitor.start(queue: DispatchQueue(label: "NodLight.Network"))
    }
    deinit { monitor.cancel() }
}

extension Conversation {
    @MainActor func connect() async {
        guard let api, phase == .active else { return }
        var delay = 1
        while !Task.isCancelled {
            do {
                try await api.listen(account: account) { event in
                    guard !Task.isCancelled else { return }
                    connected = true
                    if event.type == "delta" { live.receive(event, thread: data.threadId); data.reconcile(&live) }
                    if event.type == "refresh" || event.done == true {
                        refreshID = UUID()
                    }
                }
            } catch { if Task.isCancelled { return } }
            guard !Task.isCancelled else { return }
            if connected { delay = 1 }
            connected = false
            live = LiveText()
            refreshID = UUID()
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            delay = min(delay * 2, 30)
        }
    }
}
