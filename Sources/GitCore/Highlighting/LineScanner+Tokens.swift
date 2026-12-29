extension LineScanner {
    mutating func scanBlockComment() -> Bool {
        guard let block = language.block, matches(block.open, at: index) else { return false }
        scanUntil(block.close, from: index, body: index + block.open.count, kind: .comment)
        return true
    }

    mutating func scanLineComment() -> Bool {
        let startsWord =
            index == 0 || text[index - 1].isWhitespace || "(){};,".contains(text[index - 1])
        guard startsWord, language.line.contains(where: { matches($0, at: index) }) else {
            return false
        }
        add(index..<text.count, .comment)
        return true
    }

    mutating func scanLongString() -> Bool {
        guard let quote = language.longQuotes.first(where: { matches($0, at: index) }) else {
            return false
        }
        scanUntil(quote, from: index, body: index + quote.count, kind: .string)
        return true
    }

    mutating func scanString() -> Bool {
        let quote = text[index]
        let isAllowed = !language.isMarkup || (index > 0 && text[index - 1] == "=")
        guard language.quotes.contains(quote), isAllowed,
            let end = end(of: String(quote), from: index + 1, escapes: true)
        else { return false }
        add(index..<min(end, text.count), .string)
        return true
    }

    mutating func scanTag() -> Bool {
        guard language.isMarkup, text[index] == "<" else { return false }
        let isClosing = index + 1 < text.count && text[index + 1] == "/"
        let start = index + (isClosing ? 2 : 1)
        let end = advance(from: start) { $0.isLetter || $0.isNumber || "-:.".contains($0) }
        add(start..<end, .keyword)
        return true
    }

    mutating func scanWord() -> Bool {
        let first = text[index]
        guard first.isLetter || first == "_" || first == "$" else { return false }
        let end = advance(from: index) {
            $0.isLetter || $0.isNumber || $0 == "_" || $0 == "$"
        }
        let word = String(text[index..<end])
        let isMember = index > 0 && text[index - 1] == "."
        let isKeyword = language.keywords.contains(
            language.ignoresCase ? word.lowercased() : word
        )
        if isKeyword, !isMember {
            add(index..<end, .keyword)
        } else if language.types, first.isUppercase, word.count > 1 {
            add(index..<end, .type)
        } else {
            index = end
        }
        return true
    }

    mutating func scanNumber() -> Bool {
        let first = text[index]
        guard first.isASCII, first.isNumber, !language.isMarkup else { return false }
        add(index..<advance(from: index) { $0.isHexDigit || "._xob".contains($0) }, .number)
        return true
    }

    private func advance(from start: Int, while isPart: (Character) -> Bool) -> Int {
        var end = start
        while end < text.count, isPart(text[end]) { end += 1 }
        return end
    }
}
