import Foundation

extension Store {
    func startTimers() {
        repeatEvery(Timing.badgeRefresh) { store in
            if store.menuBarStatus != .off { store.loadBadges() }
            store.checkForUpdate()
        }
        repeatEvery(Timing.checkPolling) { $0.pollChecks() }
    }

    private func repeatEvery(
        _ interval: TimeInterval,
        _ action: @escaping @MainActor (Store) -> Void
    ) {
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                if let self { action(self) }
            }
        }
        timer.tolerance = interval / 4
        RunLoop.main.add(timer, forMode: .common)
    }
}
