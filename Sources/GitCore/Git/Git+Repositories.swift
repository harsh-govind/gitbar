import Foundation

extension Git {
    public static func topLevel(of path: String) async -> String? {
        let r = await exec(["rev-parse", "--show-toplevel"], cwd: path)
        let t = r.text.trimmingCharacters(in: .newlines)
        return r.status == 0 && !t.isEmpty ? t : nil
    }

    public static func discover(in path: String, depth: Int = 2) -> [String] {
        let fm = FileManager.default
        var found: [String] = []
        for name in ((try? fm.contentsOfDirectory(atPath: path)) ?? []).sorted()
        where !name.hasPrefix(".") && name != "node_modules" {
            let p = path + "/" + name
            var dir: ObjCBool = false
            guard fm.fileExists(atPath: p, isDirectory: &dir), dir.boolValue else { continue }
            if fm.fileExists(atPath: p + "/.git") {
                found.append(p)
            } else if depth > 1 {
                found += discover(in: p, depth: depth - 1)
            }
        }
        return found
    }

    public static func initialize(at path: String) async throws {
        try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
        let r = await exec(["-c", "init.defaultBranch=main", "init"], cwd: path)
        if r.status != 0 { throw failure(r) }
    }

    public static func clone(
        _ url: String,
        to dest: String,
        onProgress: @escaping @Sendable (String) -> Void
    ) async throws {
        let r = await exec(
            authArgs() + ["clone", "--progress", "--recurse-submodules", "--", url, dest],
            cwd: nil,
            onProgress: onProgress
        )
        if r.status != 0 { throw failure(r) }
    }
}
