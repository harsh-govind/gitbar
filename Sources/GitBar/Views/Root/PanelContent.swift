import SwiftUI

struct PanelContent: View {
    let store: Store

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Layout.panelRadius, style: .continuous)
    }

    var body: some View {
        RootView()
            .environmentObject(store)
            .clipShape(shape)
            .overlay(shape.strokeBorder(.primary.opacity(0.12)))
    }
}
