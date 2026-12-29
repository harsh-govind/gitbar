import Foundation

public struct CodeSpan: Equatable, Sendable {
    public enum Kind: Sendable { case keyword, string, comment, number, type }
    public var range: Range<Int>       // in characters
    public var kind: Kind
}

/// A small line-by-line highlighter: comments, strings, numbers, keywords and type names.
/// It has no grammar, so it stays fast and works on the fragments a diff shows.
public struct Language: Sendable {
    var line: [String] = []
    var block: (open: String, close: String)?
    var quotes: Set<Character> = ["\"", "'"]
    /// Strings that may run over several lines, longest first.
    var longQuotes: [String] = []
    var keywords: Set<String> = []
    var ignoresCase = false
    var types = true
    var isMarkup = false

    private static func words(_ s: String) -> Set<String> { Set(s.split(separator: " ").map(String.init)) }
    private static let js = words("async await break case catch class const continue debugger default delete do else export extends false finally for from function get if implements import in instanceof interface let new null of private protected public readonly return set static super switch this throw true try type typeof undefined var void while yield as enum declare namespace satisfies keyof")
    private static let c = words("abstract auto bool boolean break byte case catch char class const constexpr continue default delete do double else enum explicit extends extern false final finally float for foreach friend goto if implements import in inline instanceof int interface internal is long namespace new noexcept null nullptr operator out override package private protected public readonly ref return sealed short signed sizeof static struct super switch synchronized template this throw throws true try typedef typename union unsigned using var virtual void volatile when where while async await record include define ifdef ifndef endif")
    private static let swift = words("actor any as associatedtype async await break case catch class continue default defer deinit do else enum extension fallthrough false fileprivate final for func get guard if import in indirect init inout internal is isolated lazy let mutating nil nonisolated open operator override private protocol public repeat rethrows return self Self set some static struct subscript super switch throw throws true try typealias unowned var weak where while")
    private static let kotlin = words("abstract as break by catch class companion const constructor continue data do else enum false final finally for fun if import in init interface internal is lateinit null object open out override package private protected public return sealed super suspend this throw true try typealias val var when where while")
    private static let go = words("break case chan const continue default defer else fallthrough false for func go goto if import interface iota map nil package range return select struct switch true type var string int bool error byte")
    private static let rust = words("as async await break const continue crate dyn else enum extern false fn for if impl in let loop match mod move mut pub ref return self Self static struct super trait true type unsafe use where while str u8 u16 u32 u64 i8 i16 i32 i64 usize isize f32 f64 bool")
    private static let python = words("and as assert async await break class continue def del elif else except False finally for from global if import in is lambda None nonlocal not or pass raise return self True try while with yield match case")
    private static let ruby = words("alias and begin break case class def defined? do else elsif end ensure false for if in module next nil not or redo require rescue retry return self super then true undef unless until when while yield attr_accessor attr_reader private")
    private static let shell = words("case do done echo elif else esac exit export fi for function if in local return set shift source then unset until while readonly")
    private static let php = words("abstract and array as break case catch class clone const continue declare default do echo else elseif extends false final finally fn for foreach function global if implements include instanceof interface namespace new null or private protected public readonly require require_once return static switch throw trait true try use var while yield")
    private static let sql = words("add all alter and as asc between by case check column constraint create cross default delete desc distinct drop else end exists foreign from full group having if in index inner insert into is join key left like limit not null offset on or order outer primary references right select set table then union unique update values view when where with returning")
    private static let css = words("important media import keyframes supports layer container font-face")

    public init?(path: String) {
        let name = (path as NSString).lastPathComponent.lowercased()
        let ext = (name as NSString).pathExtension
        func slashes(_ k: Set<String>) { line = ["//"]; block = ("/*", "*/"); keywords = k }
        switch ext {
        case "js", "jsx", "ts", "tsx", "mjs", "cjs", "mts", "cts": slashes(Self.js); longQuotes = ["`"]
        case "c", "h", "cc", "cpp", "cxx", "hpp", "m", "mm", "java", "cs", "dart", "scala", "groovy": slashes(Self.c)
        case "swift": slashes(Self.swift); quotes = ["\""]; longQuotes = ["\"\"\""]
        case "kt", "kts": slashes(Self.kotlin); longQuotes = ["\"\"\""]
        case "go": slashes(Self.go); longQuotes = ["`"]
        case "rs": slashes(Self.rust); quotes = ["\""]   // ' also starts lifetimes
        case "php": slashes(Self.php); line = ["//", "#"]
        case "py", "pyi": line = ["#"]; keywords = Self.python; longQuotes = ["\"\"\"", "'''"]
        case "rb", "rake", "gemspec": line = ["#"]; keywords = Self.ruby
        case "sh", "bash", "zsh", "fish": line = ["#"]; keywords = Self.shell; types = false
        case "yml", "yaml", "toml", "ini", "conf", "env": line = ["#"]; keywords = ["true", "false", "null", "yes", "no"]; types = false
        case "json", "jsonc", "json5": line = ["//"]; quotes = ["\""]; keywords = ["true", "false", "null"]; types = false
        case "sql", "prisma": line = ["--", "//"]; block = ("/*", "*/"); keywords = Self.sql; ignoresCase = true; types = false
        case "css", "scss", "less": block = ("/*", "*/"); keywords = Self.css; types = false; if ext != "css" { line = ["//"] }
        case "html", "htm", "xml", "svg", "plist", "vue", "svelte": block = ("<!--", "-->"); types = false; isMarkup = true
        default:
            guard ["dockerfile", "makefile", "gemfile", "rakefile", ".gitignore", ".env"].contains(name) || name.hasPrefix(".env.") else { return nil }
            line = ["#"]; keywords = name == "gemfile" || name == "rakefile" ? Self.ruby : Self.shell; types = false
        }
    }

    /// What an unfinished comment or string needs to close, carried from line to line.
    public struct Carry: Equatable, Sendable {
        var close = "", kind = CodeSpan.Kind.comment
        public init() {}
    }

    public func spans(_ text: String, _ carry: inout Carry) -> [CodeSpan] {
        let s = Array(text)
        var out: [CodeSpan] = [], i = 0
        func at(_ i: Int, _ t: String) -> Bool {
            var j = i
            for c in t { guard j < s.count, s[j] == c else { return false }; j += 1 }
            return !t.isEmpty
        }
        /// Index just past `close`, or nil when it isn't on this line.
        func end(_ close: String, from: Int, escapes: Bool) -> Int? {
            var j = from
            while j < s.count {
                if escapes, s[j] == "\\" { j += 2; continue }
                if at(j, close) { return j + close.count }
                j += 1
            }
            return nil
        }
        func run(_ from: Int, _ body: Int, _ close: String, _ kind: CodeSpan.Kind) {
            if let e = end(close, from: body, escapes: kind == .string) { i = min(e, s.count); carry = Carry() }
            else { i = s.count; carry.close = close; carry.kind = kind }
            if i > from { out.append(CodeSpan(range: from..<i, kind: kind)) }
        }
        if !carry.close.isEmpty { run(0, 0, carry.close, carry.kind) }
        while i < s.count {
            let c = s[i]
            if let b = block, at(i, b.open) { run(i, i + b.open.count, b.close, .comment); continue }
            // "#" and "//" only count at the start of a word, so URLs and colours stay plain.
            if line.contains(where: { at(i, $0) }), i == 0 || s[i - 1].isWhitespace || "(){};,".contains(s[i - 1]) {
                out.append(CodeSpan(range: i..<s.count, kind: .comment)); break
            }
            if let q = longQuotes.first(where: { at(i, $0) }) { run(i, i + q.count, q, .string); continue }
            if quotes.contains(c), !isMarkup || i > 0 && s[i - 1] == "=" {
                let e = end(String(c), from: i + 1, escapes: true).map { min($0, s.count) }
                // An unmatched quote is usually an apostrophe.
                if let e { out.append(CodeSpan(range: i..<e, kind: .string)); i = e } else { i += 1 }
                continue
            }
            if isMarkup, c == "<" {
                var j = i + 1
                if j < s.count, s[j] == "/" { j += 1 }
                let start = j
                while j < s.count, s[j].isLetter || s[j].isNumber || "-:.".contains(s[j]) { j += 1 }
                if j > start { out.append(CodeSpan(range: start..<j, kind: .keyword)) }
                i = max(j, i + 1); continue
            }
            if c.isLetter || c == "_" || c == "$" {
                var j = i
                while j < s.count, s[j].isLetter || s[j].isNumber || s[j] == "_" || s[j] == "$" { j += 1 }
                let w = String(s[i..<j])
                let isMember = i > 0 && s[i - 1] == "."
                if !isMember, keywords.contains(ignoresCase ? w.lowercased() : w) { out.append(CodeSpan(range: i..<j, kind: .keyword)) }
                else if types, c.isUppercase, w.count > 1 { out.append(CodeSpan(range: i..<j, kind: .type)) }
                i = j; continue
            }
            if c.isASCII, c.isNumber, !isMarkup {
                var j = i
                while j < s.count, s[j].isHexDigit || "._xob".contains(s[j]) { j += 1 }
                out.append(CodeSpan(range: i..<j, kind: .number)); i = j; continue
            }
            i += 1
        }
        return out
    }
}

public extension FileDiff {
    /// Colour spans by line id. The old and new sides are followed separately, since each is its own file.
    func highlighted(path: String) -> [Int: [CodeSpan]] {
        guard let lang = Language(path: path), lines.count <= 8000 else { return [:] }
        var old = Language.Carry(), new = Language.Carry(), out: [Int: [CodeSpan]] = [:]
        for l in lines {
            guard l.text.count <= 2000 else { continue }
            switch l.kind {
            case .hunk: old = .init(); new = .init()
            case .del: out[l.id] = lang.spans(l.text, &old)
            case .add: out[l.id] = lang.spans(l.text, &new)
            case .context: _ = lang.spans(l.text, &old); out[l.id] = lang.spans(l.text, &new)
            case .note: break
            }
        }
        return out
    }
}

/// One row of a side-by-side diff. A hunk header or a note fills the whole row.
public struct DiffRow: Identifiable, Equatable, Sendable {
    public var id: Int
    public var full: DiffLine?
    public var left: DiffLine?
    public var right: DiffLine?
}

public extension FileDiff {
    var sideBySide: [DiffRow] {
        var rows: [DiffRow] = [], dels: [DiffLine] = [], adds: [DiffLine] = []
        func flush() {
            for i in 0..<max(dels.count, adds.count) {
                let l = i < dels.count ? dels[i] : nil, r = i < adds.count ? adds[i] : nil
                rows.append(DiffRow(id: (l ?? r)!.id, left: l, right: r))
            }
            dels = []; adds = []
        }
        for l in lines {
            switch l.kind {
            case .del:
                if !adds.isEmpty { flush() }
                dels.append(l)
            case .add: adds.append(l)
            case .context: flush(); rows.append(DiffRow(id: l.id, left: l, right: l))
            case .hunk, .note: flush(); rows.append(DiffRow(id: l.id, full: l))
            }
        }
        flush()
        return rows
    }
}
