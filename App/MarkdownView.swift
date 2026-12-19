import SwiftUI

struct MarkdownView: View {
    let source: String
    private func inline(_ text: String) -> Text {
        let parsed = try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))
        return Text(parsed ?? AttributedString(text))
    }
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        VStack(alignment: .leading, spacing: 7) {
            ForEach(Array(Block.parse(source).enumerated()), id: \.offset) { _, block in
                switch block {
                case .line(let text): inline(text)
                case .heading(let text): inline(text).font(.headline)
                case .code(let text):
                    ScrollView(.horizontal) {
                        Text(verbatim: text).font(.system(.footnote, design: .monospaced)).padding(10)
                    }.background(LightTheme.code, in: RoundedRectangle(cornerRadius: 9))
                case .table(let rows):
                    ScrollView(.horizontal) {
                        Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 7) {
                            ForEach(rows.indices, id: \.self) { i in
                                GridRow {
                                    ForEach(rows[i].indices, id: \.self) { j in
                                        inline(rows[i][j]).fontWeight(i == 0 ? .bold : .regular)
                                    }
                                }
                                if i == 0 { Divider().gridCellUnsizedAxes(.horizontal) }
                            }
                        }.padding(.vertical, 4)
                    }
                }
            }
        }
        .environment(\.openURL, OpenURLAction { url in
            url.scheme?.lowercased() == "https" ? .systemAction : .discarded
        })
    }
}
