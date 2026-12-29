import GitCore
import SwiftUI

struct KindIcon: View {
    let kind: ChangeKind
    var body: some View {
        let (name, color): (String, Color) =
            switch kind {
            case .added: ("plus.square", .green)
            case .modified: ("dot.square", .orange)
            case .deleted: ("minus.square", .red)
            case .renamed: ("arrow.right.square", .blue)
            case .conflicted: ("exclamationmark.triangle", .orange)
            }
        Image(systemName: name)
            .foregroundStyle(color)
            .help(kind.rawValue.capitalized)
            .accessibilityLabel(kind.rawValue)
    }
}
