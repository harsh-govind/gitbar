import CryptoKit
import Foundation

public struct UpdateManifest: Codable, Equatable, Sendable {
    public let version: String
    public let sha256: String
    public let signature: String

    public init(version: String, sha256: String, signature: String) {
        self.version = version
        self.sha256 = sha256
        self.signature = signature
    }

    private static func message(version: String, sha256: String) -> Data {
        Data("gitbar-update\n\(version)\n\(sha256)\n".utf8)
    }

    public static func sign(
        version: String,
        archive: Data,
        key: Curve25519.Signing.PrivateKey
    ) throws -> UpdateManifest {
        let sha256 = hash(archive)
        let signature = try key.signature(for: message(version: version, sha256: sha256))
        return UpdateManifest(
            version: version,
            sha256: sha256,
            signature: signature.base64EncodedString()
        )
    }

    public static func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    public func isSigned(by publicKey: String) -> Bool {
        guard let keyData = Data(base64Encoded: publicKey),
            let key = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData),
            let signature = Data(base64Encoded: signature)
        else { return false }
        return key.isValidSignature(
            signature,
            for: Self.message(version: version, sha256: sha256)
        )
    }

    public func matches(_ archive: Data) -> Bool { Self.hash(archive) == sha256 }
}
