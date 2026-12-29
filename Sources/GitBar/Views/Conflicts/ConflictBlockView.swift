import GitCore
import SwiftUI

struct ConflictBlockView: View {
    @EnvironmentObject var store: Store
    let block: ConflictBlock

    private var choice: ConflictChoice? { store.conflictChoices[block.id] }

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            ConflictSide(
                title: store.ourSideName,
                label: block.oursLabel,
                text: block.ours,
                tint: .blue,
                isDimmed: choice == .theirs
            )
            Divider()
            ConflictSide(
                title: store.theirSideName,
                label: block.theirsLabel,
                text: block.theirs,
                tint: .purple,
                isDimmed: choice == .ours
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: Layout.listRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Layout.listRadius)
                .strokeBorder(choice == nil ? Color.orange.opacity(0.6) : .primary.opacity(0.15))
        )
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }

    private var toolbar: some View {
        HStack(spacing: 6) {
            Image(systemName: choice == nil ? "exclamationmark.triangle" : "checkmark.circle")
                .foregroundStyle(choice == nil ? .orange : .green)
            Text("Line \(block.line)").foregroundStyle(.secondary)
            Spacer()
            button(store.ourSideName, .ours)
            button(store.theirSideName, .theirs)
            button("Both", .both)
        }
        .font(.callout)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.primary.opacity(0.04))
    }

    private func button(_ title: String, _ value: ConflictChoice) -> some View {
        Toggle(
            title,
            isOn: Binding(get: { choice == value }, set: { _ in store.choose(value, for: block) })
        )
        .toggleStyle(.button)
        .controlSize(.small)
        .accessibilityHint("Keep this side of the conflict")
    }
}
