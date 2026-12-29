import Foundation

extension Git {
    public func commit(
        message: String,
        files: [FileChange],
        partial: [String: (FileDiff, Set<Int>)] = [:],
        amend: Bool = false
    ) async throws {
        let index = await gitDir() + "/index"
        let backup = index + ".gitbar-backup"
        let fm = FileManager.default
        try? fm.removeItem(atPath: backup)
        let hadIndex = fm.fileExists(atPath: index)
        if hadIndex { try fm.copyItem(atPath: index, toPath: backup) }
        defer { try? fm.removeItem(atPath: backup) }
        do {
            var patches: [Data] = []
            var whole: [String] = []
            for f in files {
                if let (shown, excluded) = partial[f.path], !excluded.isEmpty {
                    guard try await diff(f, options: shown.options) == shown else {
                        throw GitError(
                            "\(f.path) changed after you picked lines in it. Check the selection and commit again."
                        )
                    }
                    patches.append(shown.patch(excluding: excluded))
                } else {
                    whole += [f.oldPath, f.path].compactMap { $0 }
                }
            }
            try await run(["reset", "-q"])
            if !whole.isEmpty { try await stage(whole) }
            for p in patches {
                try await run(["apply", "--cached", "--whitespace=nowarn", "-"], stdin: p)
            }
            try await run(
                ["commit", "-F", "-"] + (amend ? ["--amend", "--allow-empty"] : []),
                stdin: Data(message.utf8)
            )
        } catch {
            if hadIndex, fm.fileExists(atPath: backup) {
                _ = try? fm.replaceItemAt(
                    URL(fileURLWithPath: index),
                    withItemAt: URL(fileURLWithPath: backup)
                )
            } else if !hadIndex {
                try? fm.removeItem(atPath: index)
            }
            throw error
        }
    }

    func stage(_ paths: [String]) async throws {
        let list =
            paths.map { $0.hasSuffix("/") ? String($0.dropLast()) : $0 }.joined(separator: "\0")
            + "\0"
        try await run(
            ["update-index", "--add", "--remove", "--replace", "-z", "--stdin"],
            stdin: Data(list.utf8)
        )
    }

    public func undoCommit() async throws -> String {
        let msg = try await run(["log", "-1", "--format=%B"]).text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if await line(["rev-parse", "--verify", "-q", "HEAD~1"]) != nil {
            try await run(["reset", "--soft", "HEAD~1"])
        } else {
            try await run(["update-ref", "-d", "HEAD"])
        }
        return msg
    }
}
