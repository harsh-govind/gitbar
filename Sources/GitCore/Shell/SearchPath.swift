import Foundation

public enum SearchPath {
    private static let lock = NSLock()
    private static var folders = Defaults.searchPath

    public static var current: String {
        lock.lock()
        defer { lock.unlock() }
        return folders.joined(separator: ":")
    }

    public static func loadFromLoginShell() async {
        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
        let marker = "__P__"
        let result = await Shell.run(
            shell,
            ["-lic", "printf '\(marker)%s\(marker)' \"$PATH\""],
            timeout: Defaults.loginShellTimeout
        )
        let parts = result.text.components(separatedBy: marker)
        guard parts.count >= 3, parts[1].contains("/bin"), !parts[1].contains("\n") else { return }
        prepend(parts[1].split(separator: ":").map(String.init))
    }

    public static func find(_ name: String) -> String? {
        current.split(separator: ":")
            .map { "\($0)/\(name)" }
            .first(where: FileManager.default.isExecutableFile)
    }

    private static func prepend(_ list: [String]) {
        lock.lock()
        defer { lock.unlock() }
        folders = list + folders.filter { !list.contains($0) }
    }
}
