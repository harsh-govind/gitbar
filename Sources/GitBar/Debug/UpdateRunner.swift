#if DEBUG
    import Foundation

    @MainActor
    enum UpdateRunner {
        static func startIfAsked(_ store: Store) {
            guard CommandLine.arguments.contains("--install-update") else { return }
            Task {
                print("restored draft:", store.summary)
                store.summary = "Draft kept through an update"
                store.checkForUpdate(now: true)
                try? await Task.sleep(for: .seconds(4))
                print("found:", store.update?.version ?? "-", store.updateNote ?? "-")
                store.installUpdate()
                try? await Task.sleep(for: .seconds(20))
                print("still running, error:", store.error ?? "-")
            }
        }
    }
#endif
