import SwiftUI

struct ConflictSide: View {
    let title: String
    let label: String
    let text: Data
    let tint: Color
    let isDimmed: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(title).fontWeight(.semibold)
                Text(label)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .font(.caption)
            if text.isEmpty {
                Text("Nothing here: this side removes the lines.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                CodeLines(lines: text.codeLines)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(tint.opacity(0.1))
        .opacity(isDimmed ? 0.35 : 1)
    }
}
