import Foundation

enum Block: Equatable {
    case line(String), heading(String), code(String), table([[String]])

    static func parse(_ source: String) -> [Block] {
        let lines = source.components(separatedBy: "\n")
        var result = [Block]()
        var i = 0
        func cells(_ line: String) -> [String] {
            line.trimmingCharacters(in: .whitespaces)
                .trimmingCharacters(in: CharacterSet(charactersIn: "|"))
                .components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        }
        while i < lines.count {
            let line = lines[i]
            i += 1
            if line.hasPrefix("```") {
                let start = i
                while i < lines.count && !lines[i].hasPrefix("```") { i += 1 }
                result.append(.code(lines[start..<i].joined(separator: "\n")))
                i += 1
            } else if line.contains("|"), i < lines.count, lines[i].contains("|"),
                      cells(lines[i]).allSatisfy({ $0.range(of: "^:?-{3,}:?$", options: .regularExpression) != nil }) {
                var rows = [cells(line)]
                i += 1
                while i < lines.count && lines[i].contains("|") { rows.append(cells(lines[i])); i += 1 }
                result.append(.table(rows))
            } else if line.hasPrefix("#") && line.drop(while: { $0 == "#" }).first == " " {
                result.append(.heading(String(line.drop(while: { $0 == "#" }).dropFirst())))
            } else if line.hasPrefix("- ") || line.hasPrefix("* ") {
                result.append(.line("• " + line.dropFirst(2)))
            } else if !line.isEmpty { result.append(.line(line)) }
        }
        return result.isEmpty ? [.line(source)] : result
    }
}
