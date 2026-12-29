import Foundation

public enum Shell {
    public static func run(
        _ exe: String,
        _ args: [String],
        cwd: String? = nil,
        env: [String: String] = [:],
        stdin: Data? = nil,
        timeout: TimeInterval? = nil,
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> ProcessResult {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                cont.resume(
                    returning: ProcessRunner.run(
                        exe,
                        args,
                        cwd: cwd,
                        env: env,
                        stdin: stdin,
                        timeout: timeout,
                        onProgress: onProgress
                    )
                )
            }
        }
    }
}
