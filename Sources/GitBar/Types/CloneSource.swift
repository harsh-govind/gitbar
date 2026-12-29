import Foundation

struct CloneSource {
    let url: String

    init(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let isPath = ["/", "~", "."].contains { text.hasPrefix($0) }
        let isShorthand = text.split(separator: "/").count == 2 && !text.contains(":") && !isPath
        url = isShorthand ? "https://github.com/\(text).git" : text
    }

    var name: String {
        let last = url.split(whereSeparator: { "/:".contains($0) }).last.map(String.init) ?? ""
        return last.hasSuffix(".git") ? String(last.dropLast(4)) : last
    }
}
