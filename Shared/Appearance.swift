import SwiftUI
import UIKit

enum LightTheme {
    private static func pair(_ dark: UInt32, _ light: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
    static let accent = pair(0x33F0DB, 0x9D0043)
    static let outgoing = pair(0x33F0DB, 0xFFD0DA)
    static let navy = pair(0x06162E, 0xFFFFFF)
    static let panel = pair(0x0B223D, 0xF0F0F0)
    static let input = pair(0x0B223D, 0xFFFFFF)
    static let floor = pair(0x000000, 0xFFFFFF)
    static let code = pair(0x051023, 0xE4E4E4)
    static var sky: some View {
        LinearGradient(colors: [navy, floor], startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }
}

struct AppearanceRoot<Content: View>: View {
    @AppStorage("appearance") private var theme = "dark"
    @AppStorage("language") private var language = "auto"
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        content
            .environment(\.locale, Locale(identifier: AppLanguage.resolve(language, Locale.preferredLanguages)))
            .preferredColorScheme(theme == "light" ? .light : .dark)
            .tint(LightTheme.accent)
    }
}

struct AppearanceSettings: View {
    @AppStorage("appearance") private var theme = "dark"
    @AppStorage("language") private var language = "auto"
    var body: some View {
        Section(L("Sprache und Design","Language and appearance")) {
            Picker(L("Sprache","Language"), selection: $language) {
                Text(L("Automatisch","Automatic")).tag("auto")
                Text("Deutsch").tag("de")
                Text("English").tag("en")
            }.pickerStyle(.menu)
            Picker(L("Design","Theme"), selection: $theme) {
                Text(L("NodLight Dunkel","NodLight Dark")).tag("dark")
                Text(L("Nod Hell","Nod Light")).tag("light")
            }.pickerStyle(.menu)
            VStack(spacing: 8) {
                Text(L("Hallo Nod!","Hello Nod!")).foregroundStyle(.black)
                    .padding(.horizontal,15).padding(.vertical,9)
                    .background(LightTheme.outgoing, in: Capsule())
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Text(L("Wie kann ich helfen?","How can I help?")).foregroundStyle(Color.primary)
                    .padding(.horizontal,15).padding(.vertical,9)
                    .background(LightTheme.panel, in: Capsule())
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.font(.subheadline).padding(10).background(LightTheme.sky.clipShape(RoundedRectangle(cornerRadius: 16)))
        }
    }
}
