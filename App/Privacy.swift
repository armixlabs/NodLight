import SwiftUI
import UIKit
import UserNotifications

struct PrivacyGate: View {
    @Environment(\.scenePhase) private var phase
    @AppStorage("lock") private var enabled = false
    @State private var unlocked = false
    @State private var running = false
    @State private var session = UUID()

    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        ZStack {
            if unlocked || !enabled {
                Home()
            } else {
                LightTheme.sky
                Button { open() } label: {
                    Label(L("NodLight entsperren","Unlock NodLight"), systemImage: "faceid")
                }.buttonStyle(.borderedProminent).tint(LightTheme.outgoing).foregroundStyle(.black).disabled(running)
            }
            if phase != .active { LightTheme.sky.overlay(Image("NodMark").resizable().frame(width: 72,height: 72).clipShape(Circle())) }
        }
        .onChange(of: phase) { _, value in
            if value == .background { unlocked = false; session = UUID() }
        }
        .onChange(of: enabled) { _, value in unlocked = value }
    }
    private func open() {
        let current = session
        running = true
        Task {
            defer { running = false }
            do { try await DeviceAuth.check(); if session == current { unlocked = true } }
            catch { unlocked = false }
        }
    }
}

struct Preferences: View {
    @AppStorage("lock") private var lock = false
    @AppStorage("notices") private var notices = false
    @State private var errorMessage = ""
    @State private var busy = false
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        Form {
            AppearanceSettings()
            Section {
                Toggle(L("Face ID oder Gerätecode","Face ID or passcode"), isOn: Binding(get: { lock }, set: { value in
                    busy = true
                    Task {
                        defer { busy = false }
                        do { try await DeviceAuth.check(); lock = value; errorMessage = "" }
                        catch { errorMessage = L("Bestätigung fehlgeschlagen.","Authentication failed.") }
                    }
                })).disabled(busy)
                Text(L("Beim Wechsel in den Hintergrund wird die Sitzung beendet. Entwürfe vorher sichern.",
                       "Going to the background ends the session. Save drafts first.")).font(.footnote)
            }
            Section {
                Toggle(L("Lokale Hinweise","Local alerts"), isOn: Binding(get: { notices }, set: { value in
                    if !value { notices = false; return }
                    Task {
                        notices = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert,.sound])) == true
                        errorMessage = notices ? "" : L("Hinweise in iOS erlauben.","Allow notifications in iOS.")
                    }
                }))
                Text(L("Für neue Freigaben und beendete Aufgaben im geöffneten Chat. Kein Hintergrund-Push.",
                       "New approvals and completed tasks while the chat is open. No background push.")).font(.footnote)
            }
            #if NODLIGHT_PUSH
            RemoteSettings()
            #endif
            if !errorMessage.isEmpty { Text(errorMessage) }
            Section("NodLight 1.0 · Build 11") {
                Link("© 2026 ARMIX Labs", destination: URL(string: "https://armixlabs.com/")!)
                Text(L("Unabhängiger Client für Nod. Anfragen und Anhänge gehen an den eingetragenen Server. Dessen Modellanbieter können die Daten verarbeiten.",
                       "Independent Nod client. Requests and files go to your configured server and may be processed by its model providers.")).font(.footnote)
            }
        }.navigationTitle(L("Einstellungen","Settings"))
    }
}

final class Alerts: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    #if NODLIGHT_PUSH
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Task { @MainActor in RemoteAlerts.shared.token = deviceToken.map { String(format: "%02x", $0) }.joined() }
    }
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        Task { @MainActor in RemoteAlerts.shared.failed = true }
    }
    #endif
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
    static func compare(_ old: Snapshot, _ next: Snapshot) {
        guard UserDefaults.standard.bool(forKey: "notices") else { return }
        let previous = Set(old.requests.map(\.id))
        let review = next.requests.contains { !previous.contains($0.id) }
        let closed = ["failed","done","cancelled"]
        let active = Set((old.tasks ?? []).filter { !closed.contains($0.status) }.map(\.id))
        guard review || (next.tasks ?? []).contains(where: { active.contains($0.id) && closed.contains($0.status) }) else { return }
        let content = UNMutableNotificationContent()
        content.title = "NodLight"
        content.body = review ? L("Freigabe angefordert.","Approval requested.") : L("Aufgabe beendet.","Task ended.")
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil), withCompletionHandler: nil)
    }
}
