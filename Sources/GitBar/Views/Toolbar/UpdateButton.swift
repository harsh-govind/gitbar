import GitCore
import SwiftUI

struct UpdateButton: View {
    @EnvironmentObject var store: Store
    let update: UpdateManifest

    var body: some View {
        Button(store.isUpdating ? "Updating…" : "Update") { store.installUpdate() }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(store.busy != nil || store.overviewBusy)
            .help("Install GitBar \(update.version) and reopen")
    }
}
