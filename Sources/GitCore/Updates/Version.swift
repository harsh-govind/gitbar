public struct Version: Comparable, Sendable {
    private let parts: [Int]

    public init(_ text: String) {
        parts = text.split(separator: ".").map { Int($0.prefix(while: \.isNumber)) ?? 0 }
    }

    private func part(_ index: Int) -> Int { parts.indices.contains(index) ? parts[index] : 0 }

    private static func difference(_ left: Version, _ right: Version) -> Int {
        (0..<max(left.parts.count, right.parts.count)).lazy
            .map { left.part($0) - right.part($0) }
            .first { $0 != 0 } ?? 0
    }

    public static func < (left: Version, right: Version) -> Bool { difference(left, right) < 0 }
    public static func == (left: Version, right: Version) -> Bool { difference(left, right) == 0 }
}
