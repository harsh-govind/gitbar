import Foundation

extension Git {
    static let diffFlags = [
        "diff", "--no-ext-diff", "--no-color", "--src-prefix=a/", "--dst-prefix=b/", "-M",
    ]

    func emptyTree() async -> String {
        await line(["hash-object", "-t", "tree", "/dev/null"])
            ?? "4b825dc642cb6eb9a060e54bf8d69288fbee4904"
    }

    func headOrEmpty() async -> String {
        if await line(["rev-parse", "--verify", "-q", "HEAD"]) != nil { return "HEAD" }
        return await emptyTree()
    }

    public func diff(_ f: FileChange, options: DiffOptions = DiffOptions()) async throws -> FileDiff
    {
        let r: ProcessResult
        if f.untracked {
            guard !f.path.hasSuffix("/") else { return FileDiff() }
            r = try await run(
                Self.literal + Self.diffFlags + options.flags + [
                    "--no-index", "--", "/dev/null", f.path,
                ],
                ok: [0, 1]
            )
        } else {
            r = try await run(
                Self.literal + Self.diffFlags + options.flags + [await headOrEmpty(), "--"]
                    + [f.oldPath, f.path].compactMap { $0 }
            )
        }
        return FileDiff(parsing: r.out, options: options)
    }

    func base(of c: Commit) async -> String {
        if let p = c.parents.first { return p }
        return await emptyTree()
    }

    public func files(in span: CommitSpan) async throws -> [FileChange] {
        let r = try await run([
            "diff", "--name-status", "-z", "-M", await base(of: span.oldest), span.newest.sha,
        ])
        var it = r.out.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
            .makeIterator()
        var files: [FileChange] = []
        while let code = it.next(), let path = it.next() {
            switch code.first {
            case "R":
                files.append(FileChange(path: it.next() ?? path, oldPath: path, kind: .renamed))
            case "C": files.append(FileChange(path: it.next() ?? path, kind: .added))
            case "A": files.append(FileChange(path: path, kind: .added))
            case "D": files.append(FileChange(path: path, kind: .deleted))
            default: files.append(FileChange(path: path, kind: .modified))
            }
        }
        return files
    }

    public func diff(
        _ f: FileChange,
        in span: CommitSpan,
        options: DiffOptions = DiffOptions()
    ) async throws -> FileDiff {
        let r = try await run(
            Self.literal + Self.diffFlags + options.flags + [
                await base(of: span.oldest), span.newest.sha, "--",
            ]
                + [f.oldPath, f.path].compactMap { $0 }
        )
        return FileDiff(parsing: r.out, options: options)
    }

    public func blob(_ path: String, at rev: String) async -> Data? {
        let r = await Self.exec(["cat-file", "blob", "\(rev):\(path)"], cwd: root)
        return r.status == 0 ? r.out : nil
    }
}
