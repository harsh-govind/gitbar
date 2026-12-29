#if DEBUG
    import AppKit

    @MainActor
    final class SnapshotRunner {
        private let delegate: AppDelegate
        private let folder: String
        var store: Store { delegate.store }

        private init(delegate: AppDelegate, folder: String) {
            self.delegate = delegate
            self.folder = folder
        }

        static func startIfAsked(_ delegate: AppDelegate) {
            let arguments = CommandLine.arguments
            guard let index = arguments.firstIndex(of: "--snapshots"), arguments.count > index + 1
            else {
                return
            }
            delegate.show()
            let runner = SnapshotRunner(delegate: delegate, folder: arguments[index + 1])
            Task {
                await runner.pause(1000)
                await runner.checkShortcut()
                await runner.checkMenuBar()
                await runner.captureScreens()
                await runner.captureActions()
                NSApp.terminate(nil)
            }
        }

        func pause(_ milliseconds: Int) async {
            try? await Task.sleep(for: .milliseconds(milliseconds))
        }

        func capture(_ name: String) async {
            await pause(300)
            while store.busy != nil { await pause(100) }
            await pause(1000)
            guard let view = delegate.panel.contentView,
                let image = view.bitmapImageRepForCachingDisplay(in: view.bounds)
            else { return }
            view.cacheDisplay(in: view.bounds, to: image)
            try? image.representation(using: .png, properties: [:])?
                .write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
            let files = store.status.files.map(\.path)
            print(name, "| error:", store.error ?? "-", "| files:", files)
        }

        private func checkShortcut() async {
            print("shortcut registered:", HotKey.shared.register(store.shortcut))
            for _ in 0..<2 {
                HotKey.shared.action()
                await pause(700)
                print("after shortcut, visible:", delegate.panel.isVisible)
            }
        }

        private func checkMenuBar() async {
            for status in MenuBarStatus.allCases {
                store.menuBarStatus = status
                await pause(600)
                let button = delegate.item.button
                print("menu bar", status, button?.title ?? "", button?.toolTip ?? "")
            }
        }
    }
#endif
