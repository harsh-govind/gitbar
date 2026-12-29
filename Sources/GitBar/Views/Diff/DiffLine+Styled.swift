import GitCore
import SwiftUI

extension DiffLine {
    func styled(with spans: [CodeSpan], tint: Color) -> AttributedString {
        var styled = AttributedString(text.isEmpty ? " " : text)
        let length = text.count

        func range(_ range: Range<Int>) -> Range<AttributedString.Index> {
            let start = styled.index(styled.startIndex, offsetByCharacters: range.lowerBound)
            return start..<styled.index(start, offsetByCharacters: range.count)
        }

        for span in spans where span.range.upperBound <= length {
            styled[range(span.range)].foregroundColor = span.kind.color
        }
        if let emphasis, emphasis.upperBound <= length {
            styled[range(emphasis)].backgroundColor = tint.opacity(0.32)
        }
        return styled
    }
}
