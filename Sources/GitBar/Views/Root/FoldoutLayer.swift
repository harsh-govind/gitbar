import SwiftUI

struct FoldoutLayer: View {
    @EnvironmentObject var store: Store

    var body: some View {
        if let foldout = store.foldout {
            ZStack(alignment: .topLeading) {
                Color.black.opacity(0.18)
                    .contentShape(Rectangle())
                    .onTapGesture { store.foldout = nil }
                Group {
                    if foldout == .repos { RepoFoldout() } else { BranchFoldout() }
                }
                .frame(width: Layout.foldoutWidth)
                .frame(maxHeight: .infinity)
                .background(.regularMaterial)
                .background(Color(nsColor: .windowBackgroundColor))
                .overlay(alignment: .trailing) { edge }
                .overlay(alignment: .leading) { if foldout == .branches { edge } }
                .padding(.leading, foldout == .repos ? 0 : Layout.sidebarWidth)
            }
            .padding(.top, Layout.toolbarHeight + 1)
        }
    }

    private var edge: some View {
        Color.primary.opacity(0.15).frame(width: 1)
    }
}
