import Foundation

public enum Updates {
    public static let page = URL(string: "https://github.com/harsh-govind/gitbar/releases/latest")!
    public static let feed = URL(
        string: "https://github.com/harsh-govind/gitbar/releases/latest/download/"
    )!
    public static let publicKey = "XMytuV4jy1bgRz7VeuVEQSGqSwIhVGW3iZGk4XwAdlw="
    public static let archiveName = "GitBar.zip"
    public static let manifestName = "update.json"

    public static func latest(from feed: URL = feed) async throws -> UpdateManifest {
        var request = URLRequest(
            url: feed.appendingPathComponent(manifestName),
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: 20
        )
        request.setValue("GitBar", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        try check(response)
        let manifest = try JSONDecoder().decode(UpdateManifest.self, from: data)
        guard manifest.isSigned(by: publicKey) else {
            throw GitError("The update isn't signed by GitBar's key, so it was refused.")
        }
        return manifest
    }

    static func check(_ response: URLResponse) throws {
        if let status = (response as? HTTPURLResponse)?.statusCode, status != 200 {
            throw GitError("GitHub didn't answer. Try again later.")
        }
    }
}
