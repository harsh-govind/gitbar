import Foundation

extension Git {
    public func remotes() async -> [String] {
        await Self.exec(["remote"], cwd: root).text.split(separator: "\n").map(String.init)
    }

    public func remoteURL(_ name: String) async -> String? {
        await line(["remote", "get-url", name])
    }

    public func setRemote(_ name: String, url: String) async throws {
        let exists = await remotes().contains(name)
        if url.isEmpty {
            if exists { try await run(["remote", "remove", name]) }
        } else {
            try await run(["remote", exists ? "set-url" : "add", name, url])
        }
    }

    public static func webURL(_ remote: String) -> URL? {
        var s = remote
        if s.hasSuffix(".git") { s.removeLast(4) }
        if !s.contains("://") {
            guard !s.hasPrefix("/"), !s.hasPrefix("."), let colon = s.firstIndex(of: ":") else {
                return nil
            }
            let host = s[..<colon].split(separator: "@").last ?? ""
            return URL(string: "https://\(host)/\(s[s.index(after: colon)...])")
        }
        guard let c = URLComponents(string: s), let host = c.host,
            ["http", "https", "ssh", "git"].contains(c.scheme)
        else { return nil }
        return URL(string: "https://\(host)\(c.path)")
    }
}
