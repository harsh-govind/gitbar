import SwiftUI

struct HunkHeader: View {
    let text: String
    let isPickable: Bool
    let toggle: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Text(text)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.leading, 12)
            Spacer(minLength: 8)
            if isPickable {
                Button("Toggle block", action: toggle)
                    .buttonStyle(.link)
                    .font(.caption)
                    .padding(.trailing, 12)
            }
        }
        .font(.system(size: 11, design: .monospaced))
        .frame(height: 26)
        .background(Color.accentColor.opacity(0.07))
    }
}
