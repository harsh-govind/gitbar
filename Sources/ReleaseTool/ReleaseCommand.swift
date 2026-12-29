import Foundation
import GitCore

struct ReleaseCommand {
    private let arguments: [String]

    init(_ arguments: [String]) { self.arguments = arguments }

    func run() throws {
        switch (arguments.first, arguments.count) {
        case ("create-key", 1): print(try SigningKey.create())
        case ("sign", 4): try sign(arguments[1], version: arguments[2], to: arguments[3])
        default:
            throw GitError("Usage: ReleaseTool create-key | sign <archive> <version> <output>")
        }
    }

    private func sign(_ archive: String, version: String, to output: String) throws {
        let data = try Data(contentsOf: URL(fileURLWithPath: archive))
        let manifest = try UpdateManifest.sign(
            version: version,
            archive: data,
            key: try SigningKey.load()
        )
        guard manifest.isSigned(by: Updates.publicKey) else {
            throw GitError("This key doesn't match the public key in Updates.swift.")
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(manifest).write(to: URL(fileURLWithPath: output))
    }
}
