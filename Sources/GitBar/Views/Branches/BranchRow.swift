import GitCore
import SwiftUI

struct BranchRow: View {
    @EnvironmentObject var store: Store
    let branch: Branch

    private var age: String {
        branch.date.formatted(.relative(presentation: .named, unitsStyle: .abbreviated))
    }

    private var icon: String {
        if branch.isHead { return "checkmark" }
        return branch.worktree == nil ? "arrow.triangle.branch" : "folder"
    }

    private var hint: String {
        guard let path = branch.worktree else { return branch.name }
        return "\(branch.name)\nOpens \((path as NSString).abbreviatingWithTildeInPath)"
    }

    var body: some View {
        Row(selected: branch.isHead, action: { store.switchTo(branch) }) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 14)
                Text(branch.name)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(hint)
                Spacer(minLength: 4)
                Text(age)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        }
        .contextMenu { BranchMenu(branch: branch) }
    }
}
