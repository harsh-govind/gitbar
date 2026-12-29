import GitCore

extension Store {
    func say(_ s: String) {
        notice = s
        noticeTask?.cancel()
        noticeTask = Task {
            try? await Task.sleep(for: Timing.notice)
            if !Task.isCancelled { notice = nil }
        }
    }

    func perform(_ label: String, _ work: @escaping @MainActor (Git) async throws -> Void) {
        guard !overviewBusy else {
            say("Wait for the other repositories to finish")
            return
        }
        guard busy == nil else {
            say("Wait for “\(busy!)” to finish")
            return
        }
        busy = label
        progress = ""
        error = nil
        sheet = nil
        foldout = nil
        let g = git
        Task {
            do { try await work(g) } catch { self.error = error.localizedDescription }
            busy = nil
            progress = ""
            refresh()
        }
    }

    func report(_ o: Outcome, _ done: String, nothing: String = "Already up to date") {
        switch o {
        case .done: say(done)
        case .nothing: say(nothing)
        case .conflicts:
            tab = .changes
            say("Resolve the conflicts to continue")
        }
    }

    var onProgress: Git.Progress {
        { [weak self] s in Task { @MainActor in self?.progress = s } }
    }

    func dismissTop() -> Bool {
        if sheet != nil {
            sheet = nil
        } else if foldout != nil {
            foldout = nil
        } else if overview, repo != nil {
            overview = false
        } else if error != nil {
            error = nil
        } else {
            return false
        }
        return true
    }
}
