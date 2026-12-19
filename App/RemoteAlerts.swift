#if NODLIGHT_PUSH
import SwiftUI
import UIKit
import UserNotifications

@MainActor final class RemoteAlerts: ObservableObject {
    static let shared = RemoteAlerts()
    @Published var token = ""
    @Published var failed = false
    func register() async {
        failed = false
        guard (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert,.sound])) == true else {
            failed = true
            return
        }
        UIApplication.shared.registerForRemoteNotifications()
    }
}

struct RemoteSettings: View {
    @ObservedObject var push = RemoteAlerts.shared
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        Section("Apple Push") {
            Button(L("Gerät registrieren","Register device")) { Task { await push.register() } }
            if push.failed { Text(L("Registrierung fehlgeschlagen","Registration failed")) }
            if !push.token.isEmpty {
                Text(L("Nur in der privaten Bridge-Konfiguration verwenden.","Use only in the private bridge configuration."))
                Text(verbatim: push.token).font(.caption.monospaced()).textSelection(.enabled).privacySensitive()
                Button(L("Token ausblenden","Hide token")) { push.token = "" }
            }
        }
    }
}
#endif
