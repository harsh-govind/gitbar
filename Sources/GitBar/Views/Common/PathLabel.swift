import GitCore
import SwiftUI

struct PathLabel: View {
    let file: FileChange
    var body: some View {
        HStack(spacing: 0) {
            if !file.dir.isEmpty {
                Text(file.dir + "/")
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.head)
            }
            Text(file.name)
                .lineLimit(1)
                .truncationMode(.middle)
                .layoutPriority(1)
        }.help(file.oldPath.map { "\($0) → \(file.path)" } ?? file.path)
    }
}
