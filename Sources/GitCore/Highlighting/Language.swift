public struct Language: Sendable {
    var line: [String] = []
    var block: (open: String, close: String)?
    var quotes: Set<Character> = ["\"", "'"]
    var longQuotes: [String] = []
    var keywords: Set<String> = []
    var ignoresCase = false
    var types = true
    var isMarkup = false

    public struct Carry: Equatable, Sendable {
        var close = ""
        var kind = CodeSpan.Kind.comment

        public init() {}
    }

    init() {}

    public func spans(_ text: String, _ carry: inout Carry) -> [CodeSpan] {
        var scanner = LineScanner(text: text, language: self, carry: carry)
        let spans = scanner.scan()
        carry = scanner.carry
        return spans
    }
}
