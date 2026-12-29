import Foundation

extension Store {
    enum Sync { case publishRepo, publishBranch, pull, push, fetch }

    var sync: Sync {
        if remote == nil { return .publishRepo }
        if status.branch == nil || status.oid == nil { return .fetch }
        if status.upstream == nil { return .publishBranch }
        return status.behind > 0 ? .pull : (status.ahead > 0 ? .push : .fetch)
    }

    func runSync() {
        switch sync {
        case .publishRepo: sheet = .publishRepo
        case .publishBranch, .push: push()
        case .pull: pull()
        case .fetch: fetch()
        }
    }

    func fetch() {
        let p = onProgress
        perform("Fetching") { try await $0.fetch(p) }
    }

    func pull(rebase: Bool = false) {
        let p = onProgress
        perform("Pulling") {
            self.report(try await $0.pull(rebase: rebase, p), "Pulled latest changes")
        }
    }

    func push(force: Bool = false, then: (@MainActor () -> Void)? = nil) {
        guard let name = status.branch, let remote else {
            error = "Switch to a branch before pushing."
            return
        }
        var up: (remote: String, ref: String)?
        if status.upstream != nil, let b = current, let r = b.upstreamRemote,
            let ref = b.upstreamRef
        {
            up = (r, ref)
        }
        let go: @MainActor () -> Void = {
            let p = self.onProgress
            self.perform(force ? "Force pushing" : "Pushing") {
                try await $0.push(name, upstream: up, remote: remote, force: force, p)
                if self.isGitHub {
                    self.checksExpected[$0.root] = Date().addingTimeInterval(Timing.checksAfterPush)
                }
                self.say("Pushed \(name)")
                then?()
            }
        }
        if force {
            sheet = .confirm(
                Confirm(
                    title: "Force push \(name)?",
                    message:
                        "This replaces the branch on \(remote) with yours. It stops if someone else pushed since your last fetch.",
                    button: "Force push",
                    action: go
                )
            )
        } else if let up, up.ref != "refs/heads/" + name {
            sheet = .confirm(
                Confirm(
                    title: "Push \(name) to \(status.upstream ?? "")?",
                    message: "This branch tracks a branch with a different name.",
                    button: "Push",
                    destructive: false,
                    action: go
                )
            )
        } else {
            go()
        }
    }
}
