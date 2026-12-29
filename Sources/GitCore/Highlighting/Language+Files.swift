import Foundation

extension Language {
    public init?(path: String) {
        self.init()
        let name = (path as NSString).lastPathComponent.lowercased()
        let ext = (name as NSString).pathExtension
        func slashes(_ words: Set<String>) {
            line = ["//"]
            block = ("/*", "*/")
            keywords = words
        }
        switch ext {
        case "js", "jsx", "ts", "tsx", "mjs", "cjs", "mts", "cts":
            slashes(Keywords.javaScript)
            longQuotes = ["`"]
        case "c", "h", "cc", "cpp", "cxx", "hpp", "m", "mm", "java", "cs", "dart", "scala",
            "groovy":
            slashes(Keywords.cFamily)
        case "swift":
            slashes(Keywords.swift)
            quotes = ["\""]
            longQuotes = ["\"\"\""]
        case "kt", "kts":
            slashes(Keywords.kotlin)
            longQuotes = ["\"\"\""]
        case "go":
            slashes(Keywords.go)
            longQuotes = ["`"]
        case "rs":
            slashes(Keywords.rust)
            quotes = ["\""]
        case "php":
            slashes(Keywords.php)
            line = ["//", "#"]
        case "py", "pyi":
            line = ["#"]
            keywords = Keywords.python
            longQuotes = ["\"\"\"", "'''"]
        case "rb", "rake", "gemspec":
            line = ["#"]
            keywords = Keywords.ruby
        case "sh", "bash", "zsh", "fish":
            line = ["#"]
            keywords = Keywords.shell
            types = false
        case "yml", "yaml", "toml", "ini", "conf", "env":
            line = ["#"]
            keywords = ["true", "false", "null", "yes", "no"]
            types = false
        case "json", "jsonc", "json5":
            line = ["//"]
            quotes = ["\""]
            keywords = ["true", "false", "null"]
            types = false
        case "sql", "prisma":
            line = ["--", "//"]
            block = ("/*", "*/")
            keywords = Keywords.sql
            ignoresCase = true
            types = false
        case "css", "scss", "less":
            block = ("/*", "*/")
            keywords = Keywords.css
            types = false
            if ext != "css" { line = ["//"] }
        case "html", "htm", "xml", "svg", "plist", "vue", "svelte":
            block = ("<!--", "-->")
            types = false
            isMarkup = true
        default:
            guard
                ["dockerfile", "makefile", "gemfile", "rakefile", ".gitignore", ".env"].contains(
                    name
                ) || name.hasPrefix(".env.")
            else { return nil }
            line = ["#"]
            keywords = name == "gemfile" || name == "rakefile" ? Keywords.ruby : Keywords.shell
            types = false
        }
    }
}
