extension FileDiff {
    mutating func markEmphasis() {
        var i = 0
        while i < lines.count {
            guard lines[i].kind == .del else {
                i += 1
                continue
            }
            let d0 = i
            while i < lines.count, lines[i].kind == .del { i += 1 }
            let a0 = i
            while i < lines.count, lines[i].kind == .add { i += 1 }
            guard a0 - d0 == i - a0, a0 - d0 <= 50 else { continue }
            for k in 0..<(a0 - d0) {
                let a = Array(lines[d0 + k].text)
                let b = Array(lines[a0 + k].text)
                guard a.count < 1000, b.count < 1000 else { continue }
                var pre = 0
                while pre < min(a.count, b.count), a[pre] == b[pre] { pre += 1 }
                var suf = 0
                while suf < min(a.count, b.count) - pre,
                    a[a.count - 1 - suf] == b[b.count - 1 - suf]
                { suf += 1 }
                guard pre + suf > 0, a[..<pre].contains(where: { !$0.isWhitespace }) || suf > 0
                else { continue }
                if pre < a.count - suf { lines[d0 + k].emphasis = pre..<(a.count - suf) }
                if pre < b.count - suf { lines[a0 + k].emphasis = pre..<(b.count - suf) }
            }
        }
    }
}
