import CryptoKit
import Foundation
import GitCore

enum SigningKey {
    private static let folder = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".gitbar")
    private static let file = folder.appendingPathComponent("update-key")

    static func create() throws -> String {
        guard !FileManager.default.fileExists(atPath: file.path) else {
            throw GitError("A key already exists at \(file.path). Keep it: updates depend on it.")
        }
        let key = Curve25519.Signing.PrivateKey()
        try FileManager.default.createDirectory(
            at: folder,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        let isSaved = FileManager.default.createFile(
            atPath: file.path,
            contents: Data(key.rawRepresentation.base64EncodedString().utf8),
            attributes: [.posixPermissions: 0o600]
        )
        guard isSaved else { throw GitError("Couldn't save the key at \(file.path).") }
        return key.publicKey.rawRepresentation.base64EncodedString()
    }

    static func load() throws -> Curve25519.Signing.PrivateKey {
        guard let text = try? String(contentsOf: file, encoding: .utf8),
            let data = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines))
        else { throw GitError("No signing key at \(file.path).") }
        return try Curve25519.Signing.PrivateKey(rawRepresentation: data)
    }
}
