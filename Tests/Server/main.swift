import Foundation
let suite = CommandLine.arguments[1]
let defaults = UserDefaults(suiteName: suite)!
let store = ServerAddress(defaults)
let host = "https://nod.example.invalid:8443/"
switch CommandLine.arguments[2] {
case "write":
    assert(store.saved.isEmpty)
    store.update(host)
    assert(ServerAddress(defaults).saved == host)
    for invalid in ["http://host", "https://user:pass@host", "https://host?key=test",
                    "https://host/#secret", "https://host/api", "https://host:99999"] {
        store.update(invalid)
        assert(store.saved == host)
    }
case "relaunch":
    assert(store.saved == host)
    store.update("https://new.example.invalid")
case "clear":
    assert(store.saved == "https://new.example.invalid")
    store.update("")
case "empty":
    assert(store.saved.isEmpty)
    defaults.removePersistentDomain(forName: suite)
    print("Server storage: view recreation, restart, change and clearing passed")
default: fatalError()
}
// Flush the temporary test domain before this short-lived CLI process exits.
defaults.synchronize()
