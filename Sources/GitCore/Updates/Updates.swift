import Foundation

public enum Updates {
    public static let page = URL(string: "https://github.com/harsh-govind/gitbar/releases/latest")!
    private static let api = URL(
        string: "https://api.github.com/repos/harsh-govind/gitbar/releases/latest"
    )!

    public static func latest() async throws -> String {
        var r = URLRequest(
            url: api,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: 20
        )
        r.setValue("GitBar", forHTTPHeaderField: "User-Agent")
        r.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: r)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw GitError("GitHub didn't answer. Try again later.")
        }
        struct Release: Decodable { let tag_name: String }
        let tag = try JSONDecoder().decode(Release.self, from: data).tag_name
        return tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    }

    public static func isNewer(_ a: String, than b: String) -> Bool {
        func parts(_ s: String) -> [Int] {
            s.split(separator: ".").map { Int($0.prefix(while: \.isNumber)) ?? 0 }
        }
        let x = parts(a)
        let y = parts(b)
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0
            let r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }
}
