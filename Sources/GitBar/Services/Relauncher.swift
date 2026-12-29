import AppKit

@MainActor
enum Relauncher {
    static let flag = "--updated"

    static func relaunch(_ app: URL) throws {
        let script = """
            while /bin/kill -0 "$1" 2>/dev/null; do /bin/sleep 0.1; done
            /usr/bin/open "$2" --args \(flag)
            """
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", script, "sh", "\(getpid())", app.path]
        try process.run()
        NSApp.terminate(nil)
    }
}
