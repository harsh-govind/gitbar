import AppKit
import GitCore

extension Store {
    func chooseFolder() {
        guard
            let urls = pick(
                "Add",
                message: "Choose a repository, or a folder that contains repositories.",
                multiple: true
            )
        else { return }
        add(urls)
    }

    func pick(_ button: String, message: String, multiple: Bool = false) -> [URL]? {
        let p = NSOpenPanel()
        p.canChooseFiles = false
        p.canChooseDirectories = true
        p.canCreateDirectories = true
        p.allowsMultipleSelection = multiple
        p.prompt = button
        p.message = message
        p.level = .modalPanel
        choosingFile = true
        defer { choosingFile = false }
        NSApp.activate(ignoringOtherApps: true)
        return p.runModal() == .OK ? p.urls : nil
    }

    func add(_ urls: [URL]) {
        Task {
            var found: [String] = []
            for u in urls {
                if let top = await Git.topLevel(of: u.path) {
                    found.append(top)
                } else {
                    let path = u.path
                    let inside = await Task.detached { Git.discover(in: path) }.value
                    if inside.isEmpty && urls.count == 1 {
                        sheet = .create(path)
                        return
                    }
                    found += inside
                }
            }
            guard !found.isEmpty else {
                error = "No git repositories found there."
                return
            }
            register(found)
        }
    }
}
