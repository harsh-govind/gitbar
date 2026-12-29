import SwiftUI

struct HunkHeader: View {
    let text: String
    let isPickable: Bool
    let expand: (() -> Void)?
    let toggle: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            if let expand {
                Button(action: expand) {
                    Image(systemName: "arrow.up.and.line.horizontal.and.arrow.down")
                }
                .buttonStyle(IconButton())
                .help("Show more lines around the changes")
                .accessibilityLabel("Show more lines")
            }
            Text(text)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 8)
            if isPickable {
                Button("Toggle block", action: toggle)
                    .buttonStyle(.link)
                    .font(.caption)
            }
        }
        .padding(.leading, expand == nil ? 12 : 6)
        .padding(.trailing, 12)
        .font(.system(size: 11, design: .monospaced))
        .frame(height: 26)
        .background(Color.accentColor.opacity(0.07))
    }
}
