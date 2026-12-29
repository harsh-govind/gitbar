import SwiftUI

struct TidyBar: View {
    @EnvironmentObject var store: Store

    private var canUndo: Bool {
        store.rewritten != nil && store.rewritten?.after == store.status.oid
            && store.historyRef == nil
    }

    var body: some View {
        if canUndo {
            strip("Commits updated", button: "Undo") { store.undoTidy() }
        } else if store.tidyCommits.count > 1 {
            strip("\(store.tidyCommits.count) local commits", button: "Tidy up…") {
                store.sheet = .tidy(store.tidyCommits, squash: nil)
            }
        }
    }

    private func strip(_ text: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(text).foregroundStyle(.secondary)
                Spacer()
                Button(button, action: action)
            }
            .font(.caption)
            .buttonStyle(.link)
            .padding(.horizontal, 14)
            .frame(height: 28)
            .disabled(store.busy != nil)
            Divider()
        }
    }
}
