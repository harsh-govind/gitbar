import Foundation

public struct AppBundle: Sendable {
    public let url: URL
    public let identifier: String
    public let version: String

    public init?(_ url: URL) {
        let info = url.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: info),
            let plist = try? PropertyListSerialization.propertyList(from: data, format: nil),
            let values = plist as? [String: Any],
            let identifier = values["CFBundleIdentifier"] as? String,
            let version = values["CFBundleShortVersionString"] as? String
        else { return nil }
        self.url = url
        self.identifier = identifier
        self.version = version
    }

    public func checkReplaceable() throws {
        guard !url.path.contains("/AppTranslocation/") else {
            throw GitError("Move GitBar to your Applications folder first, then update.")
        }
        let folder = url.deletingLastPathComponent().path
        guard FileManager.default.isWritableFile(atPath: folder),
            FileManager.default.isWritableFile(atPath: url.path)
        else { throw GitError("GitBar can't write to \(folder). Download the update instead.") }
    }

    public func replace(with new: AppBundle) throws {
        guard Version(new.version) > Version(version) else {
            throw GitError("That version isn't newer than this one.")
        }
        _ = try FileManager.default.replaceItemAt(url, withItemAt: new.url)
    }
}
