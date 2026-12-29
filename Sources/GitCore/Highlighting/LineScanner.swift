struct LineScanner {
    let text: [Character]
    let language: Language
    var carry: Language.Carry
    var index = 0
    var spans: [CodeSpan] = []

    init(text: String, language: Language, carry: Language.Carry) {
        self.text = Array(text)
        self.language = language
        self.carry = carry
    }

    mutating func scan() -> [CodeSpan] {
        if !carry.close.isEmpty {
            scanUntil(carry.close, from: 0, body: 0, kind: carry.kind)
        }
        while index < text.count {
            let isHandled =
                scanBlockComment() || scanLineComment() || scanLongString() || scanString()
                || scanTag() || scanWord() || scanNumber()
            if !isHandled { index += 1 }
        }
        return spans
    }

    func matches(_ token: String, at start: Int) -> Bool {
        guard !token.isEmpty, start + token.count <= text.count else { return false }
        return zip(token, text[start...]).allSatisfy { $0 == $1 }
    }

    func end(of close: String, from start: Int, escapes: Bool) -> Int? {
        var position = start
        while position < text.count {
            if escapes, text[position] == "\\" {
                position += 2
                continue
            }
            if matches(close, at: position) { return position + close.count }
            position += 1
        }
        return nil
    }

    mutating func add(_ range: Range<Int>, _ kind: CodeSpan.Kind) {
        if !range.isEmpty { spans.append(CodeSpan(range: range, kind: kind)) }
        index = range.upperBound
    }

    mutating func scanUntil(_ close: String, from start: Int, body: Int, kind: CodeSpan.Kind) {
        if let end = end(of: close, from: body, escapes: kind == .string) {
            carry = Language.Carry()
            add(start..<min(end, text.count), kind)
        } else {
            carry.close = close
            carry.kind = kind
            add(start..<text.count, kind)
        }
    }
}
