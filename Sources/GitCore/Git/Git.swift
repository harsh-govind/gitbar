import Foundation

public struct Git: Sendable {
    public let root: String

    public init(_ root: String) { self.root = root }

    static let exe = Defaults.git

    static func env() -> [String: String] {
        [
            "GIT_TERMINAL_PROMPT": "0", "GIT_OPTIONAL_LOCKS": "0", "GIT_EDITOR": "true",
            "GIT_SEQUENCE_EDITOR": "true",
            "GIT_MERGE_AUTOEDIT": "no", "LC_ALL": "en_US.UTF-8", "GH_PROMPT_DISABLED": "1",
        ]
    }

    static func authArgs() -> [String] {
        guard let gh = SearchPath.find("gh") else { return [] }
        return ["-c", "credential.https://github.com.helper=!'\(gh)' auth git-credential"]
    }

    static func exec(
        _ args: [String],
        cwd: String?,
        stdin: Data? = nil,
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> ProcessResult {
        await Shell.run(exe, args, cwd: cwd, env: env(), stdin: stdin, onProgress: onProgress)
    }

    static func failure(_ r: ProcessResult) -> GitError {
        let e = r.err.trimmingCharacters(in: .whitespacesAndNewlines)
        let o = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return GitError(
            e.isEmpty
                ? (o.isEmpty ? "git exited with code \(r.status)" : o)
                : (o.isEmpty ? e : e + "\n" + o)
        )
    }

    @discardableResult
    public func run(
        _ args: [String],
        stdin: Data? = nil,
        ok: Set<Int32> = [0],
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async throws -> ProcessResult {
        let r = await Self.exec(args, cwd: root, stdin: stdin, onProgress: onProgress)
        guard ok.contains(r.status) else { throw Self.failure(r) }
        return r
    }

    static let literal = ["--literal-pathspecs"]

    func line(_ args: [String]) async -> String? {
        let r = await Self.exec(args, cwd: root)
        let t = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return r.status == 0 && !t.isEmpty ? t : nil
    }
}
