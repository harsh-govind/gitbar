import SwiftUI

struct RootView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(spacing: 0) {
            Toolbar()
            Divider()
            if let error = store.error { ErrorBanner(text: error) }
            content
        }
        .overlay(alignment: .topLeading) { FoldoutLayer() }
        .overlay(alignment: .bottom) { Toast() }
        .overlay { SheetHost() }
        .background { Shortcuts() }
        .dropDestination(for: URL.self) { urls, _ in
            store.add(urls)
            return true
        }
        .animation(.easeOut(duration: 0.12), value: store.notice)
    }

    @ViewBuilder private var content: some View {
        if store.repo == nil {
            Welcome()
        } else if store.overview {
            OverviewView()
        } else if let error = store.loadError {
            MissingRepo(message: error)
        } else if store.loaded {
            Workspace()
        } else {
            LoadingView()
        }
    }
}
