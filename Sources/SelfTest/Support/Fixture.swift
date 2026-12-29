import Foundation
import GitCore

final class Fixture {
    let folder: String
    let root: String
    let git: Git

    var remote: String { folder + "/remote.git" }
    var oddFolder: String { folder + "/it's odd" }

    init() async throws {
        folder = NSTemporaryDirectory() + "gitbar-test-" + UUID().uuidString
        root = folder + "/work"
        git = Git(root)
        try await Git.initialize(at: root)
        try await git.setConfig("user.name", "Test")
        try await git.setConfig("user.email", "t@example.com")
        try await git.setConfig("commit.gpgsign", "false")
    }

    func write(_ path: String, _ text: String) {
        try! text.write(toFile: root + "/" + path, atomically: true, encoding: .utf8)
    }

    func read(_ path: String) -> String? {
        try? String(contentsOfFile: root + "/" + path, encoding: .utf8)
    }

    func head(_ path: String) async -> String? {
        await git.blob(path, at: "HEAD").map { String(decoding: $0, as: UTF8.self) }
    }

    func branch(_ name: String) async throws -> Branch {
        try await git.branches().first { $0.name == name }!
    }

    func remove() { try? FileManager.default.removeItem(atPath: folder) }
}
