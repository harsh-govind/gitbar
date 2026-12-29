public struct DiffOptions: Equatable, Sendable {
    public var ignoresWhitespace: Bool

    public init(ignoresWhitespace: Bool = false) {
        self.ignoresWhitespace = ignoresWhitespace
    }

    var flags: [String] { ignoresWhitespace ? ["--ignore-all-space"] : [] }
}
