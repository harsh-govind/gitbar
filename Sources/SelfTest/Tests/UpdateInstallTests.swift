import CryptoKit
import Foundation
import GitCore

func testUpdateInstall(_ report: Report) async throws {
    let fixture = try await Fixture()
    defer { fixture.remove() }
    let folder = URL(fileURLWithPath: fixture.folder)
    let key = Curve25519.Signing.PrivateKey()

    func makeApp(_ name: String, version: String, id: String = "app.test") async throws -> URL {
        let app = folder.appendingPathComponent(name + "/GitBar.app")
        let binary = app.appendingPathComponent("Contents/MacOS/GitBar")
        try FileManager.default.createDirectory(
            at: binary.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try FileManager.default.copyItem(atPath: "/usr/bin/true", toPath: binary.path)
        let info = [
            "CFBundleIdentifier": id, "CFBundleShortVersionString": version,
            "CFBundleExecutable": "GitBar", "CFBundlePackageType": "APPL",
        ]
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
            .write(to: app.appendingPathComponent("Contents/Info.plist"))
        _ = await Shell.run("/usr/bin/codesign", ["--force", "--sign", "-", app.path])
        return app
    }
    func publish(_ app: URL, as version: String) async throws -> (UpdateManifest, URL) {
        let feed = folder.appendingPathComponent("feed-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: feed, withIntermediateDirectories: true)
        let archive = feed.appendingPathComponent(Updates.archiveName)
        _ = await Shell.run("/usr/bin/ditto", ["-c", "-k", "--keepParent", app.path, archive.path])
        let data = try Data(contentsOf: archive)
        return (try UpdateManifest.sign(version: version, archive: data, key: key), feed)
    }
    func fetch(_ manifest: UpdateManifest, _ feed: URL, _ current: AppBundle) async throws
        -> AppBundle
    {
        let work = folder.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        let download = UpdateDownload(manifest, folder: work)
        return try await download.unpack(try await download.fetch(from: feed), replacing: current)
    }
    func refuses(_ name: String, _ work: () async throws -> Void) async {
        do {
            try await work()
            report.check(false, name)
        } catch { report.check(AppBundle(installed)?.version == "1.0.0", name) }
    }

    let installed = try await makeApp("installed", version: "1.0.0")
    let current = AppBundle(installed)!
    let (good, feed) = try await publish(try await makeApp("new", version: "2.0.0"), as: "2.0.0")

    await refuses("a wrong version is refused") {
        let (manifest, feed) = try await publish(
            try await makeApp("wrong", version: "1.5.0"),
            as: "3.0.0"
        )
        _ = try await fetch(manifest, feed, current)
    }
    await refuses("a different app is refused") {
        let (manifest, feed) = try await publish(
            try await makeApp("other", version: "3.0.0", id: "app.other"),
            as: "3.0.0"
        )
        _ = try await fetch(manifest, feed, current)
    }
    await refuses("a tampered download is refused") {
        let tampered = feed.deletingLastPathComponent().appendingPathComponent("tampered")
        try FileManager.default.createDirectory(at: tampered, withIntermediateDirectories: true)
        try Data("bad".utf8).write(to: tampered.appendingPathComponent(Updates.archiveName))
        _ = try await fetch(good, tampered, current)
    }
    await refuses("an older version is refused") {
        let (manifest, feed) = try await publish(
            try await makeApp("old", version: "0.9.0"),
            as: "0.9.0"
        )
        try current.replace(with: try await fetch(manifest, feed, current))
    }
    try current.replace(with: try await fetch(good, feed, current))
    let check = await Shell.run("/usr/bin/codesign", ["--verify", "--strict", installed.path])
    report.check(
        AppBundle(installed)?.version == "2.0.0" && check.status == 0,
        "an update replaces the app"
    )
}
