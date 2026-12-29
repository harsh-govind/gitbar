import AppKit

extension Store {
    var editor: Editor? { installedEditors.first { $0.id == editorID } ?? installedEditors.first }

    func open(_ u: URL) { NSWorkspace.shared.open(u) }

    func openWeb(_ path: String = "") {
        if let w = webURL, let u = URL(string: w.absoluteString + path) { open(u) }
    }

    func openInEditor(_ path: String? = nil) {
        guard let repo, let app = editor?.appURL else { return }
        launch(URL(fileURLWithPath: path.map { repo.path + "/" + $0 } ?? repo.path), app)
    }

    func openTerminal() {
        guard let repo,
            let app =
                (installedTerminals.first { $0.id == terminalID } ?? installedTerminals.first)?
                .appURL
        else { return }
        launch(URL(fileURLWithPath: repo.path), app)
    }

    func launch(_ u: URL, _ app: URL) {
        NSWorkspace.shared.open([u], withApplicationAt: app, configuration: .init()) { _, e in
            if let e { Task { @MainActor in self.error = e.localizedDescription } }
        }
    }

    func reveal(_ path: String? = nil, in r: Repo? = nil) {
        guard let r = r ?? repo else { return }
        NSWorkspace.shared.activateFileViewerSelecting([
            URL(fileURLWithPath: path.map { r.path + "/" + $0 } ?? r.path)
        ])
    }

    func copy(_ s: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(s, forType: .string)
        say("Copied")
    }
}
