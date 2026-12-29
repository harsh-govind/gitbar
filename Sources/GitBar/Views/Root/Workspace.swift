import SwiftUI

struct Workspace: View {
    @EnvironmentObject var store: Store

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                TabBar()
                if store.tab == .changes { ChangesView() } else { HistoryView() }
            }
            .frame(width: Layout.sidebarWidth)
            Divider()
            Group {
                if store.tab == .changes { ChangesDetail() } else { CommitDetail() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .textBackgroundColor).opacity(0.6))
        }
    }
}
