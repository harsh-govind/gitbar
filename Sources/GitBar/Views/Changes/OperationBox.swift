import SwiftUI

struct OperationBox: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let n = store.conflicts.count
        let t = store.operation?.title ?? ""
        VStack(alignment: .leading, spacing: 8) {
            Text("\(t) in progress").fontWeight(.semibold)
            Text(
                n == 0
                    ? "All conflicts are resolved."
                    : "\(n) \(n == 1 ? "file has" : "files have") conflicts. Choose a side for each, or fix them in your editor."
            )
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Abort") { store.askAbort() }
                Button("Continue") { store.continueOperation() }.buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
            .disabled(store.busy != nil)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
    }
}
