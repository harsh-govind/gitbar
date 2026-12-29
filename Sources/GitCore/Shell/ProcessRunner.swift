import Foundation

enum ProcessRunner {
    private final class Buffer: @unchecked Sendable { var data = Data() }

    static func run(
        _ executable: String,
        _ arguments: [String],
        cwd: String?,
        env: [String: String],
        stdin: Data?,
        timeout: TimeInterval?,
        onProgress: (@Sendable (String) -> Void)?
    ) -> ProcessResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = environment(adding: env)
        if let cwd { process.currentDirectoryURL = URL(fileURLWithPath: cwd) }

        let output = Pipe()
        let errors = Pipe()
        let input = Pipe()
        process.standardOutput = output
        process.standardError = errors
        process.standardInput = stdin == nil ? FileHandle.nullDevice : input
        do {
            try process.run()
        } catch {
            return ProcessResult(
                status: -1,
                out: Data(),
                err: "Could not run \(executable): \(error.localizedDescription)"
            )
        }

        let collected = Buffer()
        let messages = Buffer()
        let group = DispatchGroup()
        let queue = DispatchQueue.global(qos: .userInitiated)
        queue.async(group: group) {
            collected.data = output.fileHandleForReading.readDataToEndOfFile()
        }
        queue.async(group: group) {
            read(errors.fileHandleForReading, into: messages, onProgress: onProgress)
        }
        if let stdin {
            queue.async(group: group) { write(stdin, to: input.fileHandleForWriting) }
        }
        if let timeout {
            queue.asyncAfter(deadline: .now() + timeout) {
                if process.isRunning { process.terminate() }
            }
        }
        process.waitUntilExit()
        group.wait()
        return ProcessResult(
            status: process.terminationStatus,
            out: collected.data,
            err: String(decoding: messages.data, as: UTF8.self)
        )
    }

    private static func environment(adding extra: [String: String]) -> [String: String] {
        ProcessInfo.processInfo.environment
            .filter { !$0.key.hasPrefix("GIT_") }
            .merging(["PATH": SearchPath.current]) { $1 }
            .merging(extra) { $1 }
    }

    private static func read(
        _ handle: FileHandle,
        into buffer: Buffer,
        onProgress: (@Sendable (String) -> Void)?
    ) {
        while true {
            let chunk = handle.availableData
            if chunk.isEmpty { return }
            buffer.data.append(chunk)
            let lines = String(decoding: chunk, as: UTF8.self).split(whereSeparator: \.isNewline)
            if let line = lines.last(where: { !$0.allSatisfy(\.isWhitespace) }) {
                onProgress?(String(line))
            }
        }
    }

    private static func write(_ data: Data, to handle: FileHandle) {
        _ = fcntl(handle.fileDescriptor, F_SETNOSIGPIPE, 1)
        try? handle.write(contentsOf: data)
        try? handle.close()
    }
}
