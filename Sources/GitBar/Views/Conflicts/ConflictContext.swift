import SwiftUI

struct ConflictContext: View {
    let text: Data
    let isFirst: Bool
    let isLast: Bool

    var body: some View {
        let lines = text.codeLines
        let limit = Limits.conflictContext
        VStack(spacing: 0) {
            if lines.count <= limit * 2, !isFirst, !isLast {
                CodeLines(lines: lines)
            } else {
                if !isFirst { CodeLines(lines: Array(lines.prefix(limit))) }
                Text("⋯")
                    .foregroundStyle(.tertiary)
                    .padding(.vertical, 2)
                if !isLast { CodeLines(lines: Array(lines.suffix(limit))) }
            }
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 26)
    }
}
