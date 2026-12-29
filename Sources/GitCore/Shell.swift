import Foundation

public struct ProcResult: Sendable {
    public let status: Int32
    public let out: Data
    public let err: String
    public var text: String { String(decoding: out, as: UTF8.self) }
}

public struct GitError: LocalizedError {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var errorDescription: String? { message }
}

public enum Shell {
    private static let lock = NSLock()
    private static var _path = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

    /// PATH handed to git, hooks, gh, gpg and LFS. GUI apps only inherit a minimal one.
    public static var path: String {
        lock.lock(); defer { lock.unlock() }
        return _path
    }

    /// Picks up the PATH of the user's login shell, so hooks find node, nvm and so on.
    public static func loadLoginPath() async {
        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
        let r = await run(shell, ["-lic", "printf '__P__%s__P__' \"$PATH\""], timeout: 8)
        let parts = r.text.components(separatedBy: "__P__")
        guard parts.count >= 3, parts[1].contains("/bin"), !parts[1].contains("\n") else { return }
        setPath(parts[1])
    }

    private static func setPath(_ p: String) {
        lock.lock(); defer { lock.unlock() }
        let extra = _path.split(separator: ":").map(String.init).filter { !p.split(separator: ":").map(String.init).contains($0) }
        _path = ([p] + extra).joined(separator: ":")
    }

    public static func which(_ name: String) -> String? {
        for dir in path.split(separator: ":") {
            let p = "\(dir)/\(name)"
            if FileManager.default.isExecutableFile(atPath: p) { return p }
        }
        return nil
    }

    public static func run(_ exe: String, _ args: [String], cwd: String? = nil, env: [String: String] = [:],
                           stdin: Data? = nil, timeout: TimeInterval? = nil,
                           onProgress: (@Sendable (String) -> Void)? = nil) async -> ProcResult {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                cont.resume(returning: runSync(exe, args, cwd: cwd, env: env, stdin: stdin, timeout: timeout, onProgress: onProgress))
            }
        }
    }

    private final class Box: @unchecked Sendable { var data = Data() }

    private static func runSync(_ exe: String, _ args: [String], cwd: String?, env: [String: String],
                                stdin: Data?, timeout: TimeInterval?, onProgress: (@Sendable (String) -> Void)?) -> ProcResult {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: exe)
        p.arguments = args
        if let cwd { p.currentDirectoryURL = URL(fileURLWithPath: cwd) }
        var e = ProcessInfo.processInfo.environment
        for k in e.keys where k.hasPrefix("GIT_") { e[k] = nil }
        e["PATH"] = path
        e.merge(env) { $1 }
        p.environment = e

        let outPipe = Pipe(), errPipe = Pipe(), inPipe = Pipe()
        p.standardOutput = outPipe
        p.standardError = errPipe
        p.standardInput = stdin == nil ? FileHandle.nullDevice : inPipe
        do { try p.run() } catch {
            return ProcResult(status: -1, out: Data(), err: "Could not run \(exe): \(error.localizedDescription)")
        }

        let out = Box(), err = Box()
        let group = DispatchGroup()
        let q = DispatchQueue.global(qos: .userInitiated)
        q.async(group: group) { out.data = outPipe.fileHandleForReading.readDataToEndOfFile() }
        q.async(group: group) {
            while true {
                let chunk = errPipe.fileHandleForReading.availableData
                if chunk.isEmpty { break }
                err.data.append(chunk)
                if let onProgress,
                   let line = String(decoding: chunk, as: UTF8.self)
                    .split(whereSeparator: { $0.isNewline }).last(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) {
                    onProgress(String(line))
                }
            }
        }
        if let stdin {
            let h = inPipe.fileHandleForWriting
            _ = fcntl(h.fileDescriptor, F_SETNOSIGPIPE, 1)
            q.async(group: group) { try? h.write(contentsOf: stdin); try? h.close() }
        }
        if let timeout {
            q.asyncAfter(deadline: .now() + timeout) { if p.isRunning { p.terminate() } }
        }
        p.waitUntilExit()
        group.wait()
        return ProcResult(status: p.terminationStatus, out: out.data, err: String(decoding: err.data, as: UTF8.self))
    }
}
