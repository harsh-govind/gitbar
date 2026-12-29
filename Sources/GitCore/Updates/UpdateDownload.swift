import Foundation

public struct UpdateDownload: Sendable {
    let manifest: UpdateManifest
    let folder: URL

    public init(_ manifest: UpdateManifest, folder: URL) {
        self.manifest = manifest
        self.folder = folder
    }

    public func fetch(
        from feed: URL = Updates.feed,
        onProgress: @escaping @Sendable (Double) -> Void = { _ in }
    ) async throws -> URL {
        let source = feed.appendingPathComponent(Updates.archiveName)
        let (file, response) = try await URLSession.shared.download(
            from: source,
            delegate: DownloadProgress(onProgress)
        )
        defer { try? FileManager.default.removeItem(at: file) }
        try Updates.check(response)
        guard manifest.matches(try Data(contentsOf: file)) else {
            throw GitError("The download doesn't match the signed update, so it was refused.")
        }
        let archive = folder.appendingPathComponent(Updates.archiveName)
        try FileManager.default.moveItem(at: file, to: archive)
        return archive
    }

    public func unpack(_ archive: URL, replacing current: AppBundle) async throws -> AppBundle {
        let target = folder.appendingPathComponent("new")
        try await run("/usr/bin/ditto", ["-x", "-k", archive.path, target.path])
        guard let app = AppBundle(target.appendingPathComponent("GitBar.app")),
            app.identifier == current.identifier, app.version == manifest.version
        else { throw GitError("The update doesn't contain the expected app.") }
        try await run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.url.path])
        return app
    }

    private func run(_ tool: String, _ arguments: [String]) async throws {
        let result = await Shell.run(tool, arguments)
        guard result.status == 0 else { throw GitError("The update is damaged: \(result.err)") }
    }
}
