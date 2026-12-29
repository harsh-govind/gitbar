import GitCore
import SwiftUI

struct BranchPicker: View {
    let branches: [Branch]
    @Binding var picked: Branch?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 1) {
                ForEach(branches) { branch in
                    Row(selected: picked == branch, action: { picked = branch }) {
                        HStack {
                            Text(branch.name)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            Text(branch.date.formatted(.relative(presentation: .named)))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .frame(height: 190)
    }
}
