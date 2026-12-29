import Foundation

public enum Updates {
    public static let page = URL(string: "https://github.com/harsh-govind/gitbar/releases/latest")!
    private static let api = URL(string: "https://api.github.com/repos/harsh-govind/gitbar/releases/latest")!

    /// Version number of the newest release. Sends nothing about this Mac or its repositories.
    public static func latest() async throws -> String {
        var r = URLRequest(url: api, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        r.setValue("GitBar", forHTTPHeaderField: "User-Agent")
        r.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: r)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw GitError("GitHub didn't answer. Try again later.") }
        struct Release: Decodable { let tag_name: String }
        let tag = try JSONDecoder().decode(Release.self, from: data).tag_name
        return tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    }

    /// Compares dotted versions by number, so 1.10 is newer than 1.9 and 1.0 equals 1.0.0.
    public static func isNewer(_ a: String, than b: String) -> Bool {
        func parts(_ s: String) -> [Int] { s.split(separator: ".").map { Int($0.prefix(while: \.isNumber)) ?? 0 } }
        let x = parts(a), y = parts(b)
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }
}
