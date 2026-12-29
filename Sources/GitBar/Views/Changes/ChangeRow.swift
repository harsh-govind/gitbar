import GitCore
import SwiftUI

struct ChangeRow: View {
    @EnvironmentObject var store: Store
    let file: FileChange

    var body: some View {
        HStack(spacing: 6) {
            if store.operation == nil {
                CheckBox(state: store.check(file), label: "Include \(file.path)") {
                    store.toggle(file)
                }
            }
            PathLabel(file: file)
            Spacer(minLength: 4)
            KindIcon(kind: file.kind)
        }
    }
}
