import GitCore
import SwiftUI

struct BranchRow: View {
    @EnvironmentObject var store: Store
    let branch: Branch

    private var age: String {
        branch.date.formatted(.relative(presentation: .named, unitsStyle: .abbreviated))
    }

    var body: some View {
        Row(selected: branch.isHead, action: { store.switchTo(branch) }) {
            HStack(spacing: 8) {
                Image(systemName: branch.isHead ? "checkmark" : "arrow.triangle.branch")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 14)
                Text(branch.name)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(branch.name)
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
