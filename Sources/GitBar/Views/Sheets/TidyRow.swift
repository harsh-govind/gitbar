import SwiftUI

struct TidyRow: View {
    @Binding var item: TidyItem
    let isFirst: Bool
    let isLast: Bool
    let move: (Int) -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: item.squash ? "arrow.turn.right.down" : "line.3.horizontal")
                .foregroundStyle(.secondary)
                .frame(width: 16)
            subject
            Button(item.squash ? "Keep" : "Squash") { item.squash.toggle() }
                .controlSize(.small)
                .disabled(isLast)
                .help(item.squash ? "Keep this as its own commit" : "Combine with the commit below")
            Button {
                move(-1)
            } label: {
                Image(systemName: "chevron.up")
            }
            .disabled(isFirst)
            .accessibilityLabel("Move up")
            Button {
                move(1)
            } label: {
                Image(systemName: "chevron.down")
            }
            .disabled(isLast)
            .accessibilityLabel("Move down")
        }
        .buttonStyle(.borderless)
        .frame(height: 32)
        .listRowSeparator(.hidden)
    }

    @ViewBuilder private var subject: some View {
        if item.squash {
            Text(item.subject)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            TextField("Summary", text: $item.subject)
                .textFieldStyle(.plain)
                .accessibilityLabel("Message of \(item.commit.short)")
        }
    }
}
