import SwiftUI

struct ShortcutRecorder: View {
    @EnvironmentObject var store: Store
    @LocalState private var monitor: Any?

    var body: some View {
        HStack(spacing: 6) {
            Button(monitor != nil ? "Press keys…" : store.shortcut?.label ?? "None") {
                monitor == nil ? start() : stop()
            }
            .help("Click, then press the keys you want").accessibilityLabel(
                "Shortcut: \(store.shortcut?.label ?? "none")"
            )
            if store.shortcut != nil, monitor == nil {
                Button {
                    store.setShortcut(nil)
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Remove shortcut")
                .accessibilityLabel("Remove shortcut")
            }
        }.onDisappear { stop() }
    }

    private func start() {
        HotKey.shared.register(nil)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
            if e.keyCode == 53 {
                stop()
            } else if let s = Shortcut(e) {
                stop()
                store.setShortcut(s)
            } else {
                NSSound.beep()
            }
            return nil
        }
    }
    private func stop() {
        guard let m = monitor else { return }
        NSEvent.removeMonitor(m)
        monitor = nil
        HotKey.shared.register(store.shortcut)
    }
}
