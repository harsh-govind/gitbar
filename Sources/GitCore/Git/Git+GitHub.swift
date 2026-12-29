import Foundation

extension Git {
    static func gh(_ args: [String], cwd: String?) async throws -> Data {
        guard let exe = SearchPath.find("gh") else {
            throw GitError(
                "This needs the GitHub CLI. Install it with: brew install gh, then run: gh auth login"
            )
        }
        let r = await Shell.run(
            exe,
            args,
            cwd: cwd,
            env: ["GH_PROMPT_DISABLED": "1", "GIT_TERMINAL_PROMPT": "0"]
        )
        guard r.status == 0 else { throw failure(r) }
        return r.out
    }

    public func pullRequests() async throws -> [PullRequest] {
        try JSONDecoder().decode(
            [PullRequest].self,
            from: try await Self.gh(
                [
                    "pr", "list", "--limit", "50", "--json",
                    "number,title,headRefName,isDraft,url,author,statusCheckRollup",
                ],
                cwd: root
            )
        )
    }

    public static func gitHubLogin() async throws -> String {
        String(decoding: try await gh(["api", "user", "--jq", ".login"], cwd: nil), as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func checkoutPR(_ n: Int) async throws {
        _ = try await Self.gh(["pr", "checkout", "\(n)"], cwd: root)
    }

    public func publish(name: String, isPrivate: Bool) async throws {
        let hasCommits = await line(["rev-parse", "--verify", "-q", "HEAD"]) != nil
        guard hasCommits else { throw GitError("Make a first commit before publishing.") }
        _ = try await Self.gh(
            [
                "repo", "create", name, isPrivate ? "--private" : "--public", "--source", root,
                "--remote", "origin", "--push",
            ],
            cwd: root
        )
    }

    public static func hostedRepos() async throws -> [HostedRepo] {
        try JSONDecoder().decode(
            [HostedRepo].self,
            from: try await gh(
                ["repo", "list", "--limit", "300", "--json", "nameWithOwner,isPrivate,url"],
                cwd: nil
            )
        )
    }
}
