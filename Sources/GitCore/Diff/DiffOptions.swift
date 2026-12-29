public struct DiffOptions: Equatable, Sendable {
    public static let defaultContext = 3

    public var ignoresWhitespace: Bool
    public var context: Int

    public init(ignoresWhitespace: Bool = false, context: Int = defaultContext) {
        self.ignoresWhitespace = ignoresWhitespace
        self.context = context
    }

    var flags: [String] {
        ["--unified=\(context)"] + (ignoresWhitespace ? ["--ignore-all-space"] : [])
    }
}
