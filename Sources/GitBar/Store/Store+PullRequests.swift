import Foundation

extension Store {
    var isGitHub: Bool { webURL?.host?.contains("github") == true }

    func loadPullRequests() {
        let g = git
        let r = repo
        pullRequestError = nil
        Task {
            do {
                let p = try await g.pullRequests()
                if repo == r { await received(p, for: g.root) }
            } catch { if repo == r { pullRequestError = error.localizedDescription } }
        }
    }

    func createPullRequest() {
        guard let webURL, let name = status.branch else { return }
        let enc = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
        let open: @MainActor () -> Void = {
            if let u = URL(string: "\(webURL.absoluteString)/compare/\(enc)?expand=1") {
                self.open(u)
            }
        }
        if status.upstream == nil || status.ahead > 0 {
            sheet = .confirm(
                Confirm(
                    title: "Push \(name) first?",
                    message:
                        "Your latest commits aren't on \(remote ?? "the remote") yet. They need to be there before you open a pull request.",
                    button: "Push and continue",
                    destructive: false
                ) {
                    self.push(then: open)
                }
            )
        } else {
            open()
        }
    }
}
