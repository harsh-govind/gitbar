import Foundation

extension Git {
    public func discard(_ files: [FileChange]) async throws {
        let fm = FileManager.default
        let unborn = await line(["rev-parse", "--verify", "-q", "HEAD"]) == nil
        for f in files where !f.submodule {
            let p = root + "/" + f.path
            if (try? fm.attributesOfItem(atPath: p)) != nil {
                try fm.trashItem(at: URL(fileURLWithPath: p), resultingItemURL: nil)
            }
        }
        func paths(_ x: [String]) -> Data { Data((x.joined(separator: "\0") + "\0").utf8) }
        let fromFile = ["--pathspec-from-file=-", "--pathspec-file-nul"]
        let tracked = files.filter { !$0.untracked }
        let all = tracked.flatMap { [$0.oldPath, $0.path].compactMap { $0 } }
        if !all.isEmpty {
            try await run(
                Self.literal
                    + (unborn
                        ? ["rm", "-q", "--cached", "-f", "--ignore-unmatch"] : ["reset", "-q"])
                    + fromFile,
                stdin: paths(all)
            )
        }
        let restore = tracked.filter { $0.kind != .added && !$0.submodule }.map {
            $0.oldPath ?? $0.path
        }
        if !restore.isEmpty {
            try await run(Self.literal + ["checkout", "HEAD"] + fromFile, stdin: paths(restore))
        }
        for f in files where f.submodule && f.kind != .added {
            try await run(
                Self.literal + ["submodule", "update", "--init", "--force", "--", f.path]
            )
        }
    }

    public func ignore(_ pattern: String) throws {
        let p = root + "/.gitignore"
        var s =
            FileManager.default.fileExists(atPath: p)
            ? try String(contentsOfFile: p, encoding: .utf8) : ""
        if !s.isEmpty && !s.hasSuffix("\n") { s += "\n" }
        try (s + pattern + "\n").write(toFile: p, atomically: true, encoding: .utf8)
    }
}
