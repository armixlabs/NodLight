import SwiftUI

struct BrandHeader: View {
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        HStack(spacing: 16) {
            Image("NodMark").resizable().scaledToFit()
                .frame(width: 76, height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                (Text("Nod").foregroundColor(.primary) + Text("Light").foregroundColor(LightTheme.accent))
                    .font(.largeTitle.bold()).minimumScaleFactor(0.65).lineLimit(1)
                Text(L("Dein Nod unterwegs", "Your Nod on the go")).font(.subheadline).foregroundStyle(.secondary)
            }
        }.padding(.vertical, 8)
    }
}
