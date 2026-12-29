import GitCore
import SwiftUI

struct VersionInfo: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(store.version.map { "Version \($0)" } ?? "Development build")
            if let update = store.update {
                HStack(spacing: 8) {
                    Button("Update to \(update.version)") { store.installUpdate() }
                        .disabled(store.busy != nil || store.overviewBusy)
                    Button("What's new") { store.open(Updates.page) }
                }
            } else if let note = store.updateNote {
                Text(note)
            } else {
                Button("Check for updates") { store.checkForUpdate(now: true) }
            }
        }
        .buttonStyle(.link)
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}
