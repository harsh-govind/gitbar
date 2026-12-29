import SwiftUI

extension AppDelegate {
    func buildPanel() {
        let size = NSSize(
            width: max(Layout.panelSize.width, Preferences.value(.width) ?? 0),
            height: max(Layout.panelSize.height, Preferences.value(.height) ?? 0)
        )
        panel = Panel(size: size)
        panel.delegate = self
        panel.onEscape = { [weak self] in
            if self?.store.dismissTop() == false { self?.hide() }
        }
        panel.contentView = makeContentView()
        panel.setContentSize(size)
    }

    private func makeContentView() -> NSView {
        let background = PanelBackground()
        let host = NSHostingView(rootView: PanelContent(store: store))
        host.sizingOptions = []
        host.frame = background.bounds
        host.autoresizingMask = [.width, .height]
        background.addSubview(host)
        return background
    }
}
