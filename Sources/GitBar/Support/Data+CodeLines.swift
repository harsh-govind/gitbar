import Foundation

extension Data {
    var codeLines: [String] {
        var lines = split(separator: 10, omittingEmptySubsequences: false).map {
            String(decoding: $0, as: UTF8.self)
                .replacingOccurrences(of: "\r", with: "")
                .replacingOccurrences(of: "\t", with: "    ")
        }
        if lines.last?.isEmpty == true { lines.removeLast() }
        return lines
    }
}
