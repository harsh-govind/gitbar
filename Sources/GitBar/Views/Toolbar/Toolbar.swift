import GitCore
import SwiftUI

struct Toolbar: View {
    @EnvironmentObject var store: Store

    var body: some View {
        HStack(spacing: 0) {
            Segment(
                icon: store.overview ? "square.stack" : "folder",
                caption: store.overview ? "Showing" : "Current repository",
                title: store.overview ? "All repositories" : store.repo?.name ?? "None",
                open: store.foldout == .repos
            ) {
                store.foldout = store.foldout == .repos ? nil : .repos
            }.frame(width: Layout.sidebarWidth)
            Divider()
            if store.repo != nil, store.loadError == nil, !store.overview {
                Segment(
                    icon: "arrow.triangle.branch",
                    caption: store.operation == .rebase ? "Rebasing" : "Current branch",
                    title: store.branchLabel,
                    open: store.foldout == .branches
                ) {
                    store.foldout = store.foldout == .branches ? nil : .branches
                }.frame(minWidth: 140, maxWidth: 240)
                Divider()
                SyncButton().frame(minWidth: 150, maxWidth: 250)
                Divider()
            }
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                if let v = store.update {
                    Button("Update") { store.open(Updates.page) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .help("GitBar \(v) is available")
                }
                Button {
                    store.pinned.toggle()
                } label: {
                    Image(systemName: store.pinned ? "pin.fill" : "pin")
                }
                .help(
                    store.pinned
                        ? "Close when you click elsewhere" : "Keep open when you click elsewhere"
                )
                .accessibilityLabel(store.pinned ? "Unpin window" : "Pin window")
                MoreMenu()
            }
            .buttonStyle(IconButton()).padding(.horizontal, 10)
        }
        .frame(height: Layout.toolbarHeight)
    }
}
