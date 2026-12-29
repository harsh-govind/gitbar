#if DEBUG
import AppKit
import GitCore

/// Debug builds only: `GitBar --snapshots <folder>` walks through the main screens and saves each as a PNG.
/// It commits and merges in the selected repository, so point it at a throwaway one.
extension AppDelegate {
    func runSnapshots(to dir: String, view: NSView) {
        let s = store
        func shot(_ name: String) async {
            try? await Task.sleep(for: .milliseconds(1300))
            guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
            view.cacheDisplay(in: view.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
            print(name, "| error:", s.error ?? "-", "| files:", s.status.files.map(\.path), "| op:", s.operation?.rawValue ?? "-")
        }
        Task {
            try? await Task.sleep(for: .seconds(1))
            print("shortcut registered:", HotKey.shared.register(s.shortcut))
            for _ in 0..<2 {
                HotKey.shared.action()
                try? await Task.sleep(for: .milliseconds(700))
                print("after shortcut, visible:", self.panel.isVisible, "app hidden:", NSApp.isHidden)
            }
            for m in MenuBarStatus.allCases {
                s.menuBarStatus = m
                try? await Task.sleep(for: .milliseconds(600))
                print("menu bar", m.rawValue, "title:", self.item.button?.title ?? "", "tip:", self.item.button?.toolTip ?? "")
                if let b = self.item.button, let rep = b.bitmapImageRepForCachingDisplay(in: b.bounds) {
                    b.cacheDisplay(in: b.bounds, to: rep)
                    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(dir)/icon-\(m.rawValue).png"))
                }
            }
            print("latest release:", (try? await Updates.latest()) ?? "failed")
            s.update = "9.9.9"
            s.sheet = .appSettings; await shot("0-settings"); s.update = nil; s.sheet = nil
            s.openOverview(); s.fetchAll(); await shot("11-overview")
            s.pullAll(); await shot("12-overview-pulled"); s.overview = false
            func check(_ n: String, _ c: String) -> String { #"{"name":"\#(n)","status":"\#(c.isEmpty ? "QUEUED" : "COMPLETED")","conclusion":"\#(c)"}"# }
            let demo = [("Add hourly forecast", check("test", "SUCCESS")), ("Cache API responses", check("test", "FAILURE")), ("Update dependencies", check("test", ""))].enumerated().map {
                #"{"number":\#(14 - $0.offset),"title":"\#($0.element.0)","headRefName":"b","isDraft":false,"url":"https://github.com","author":{"login":"demo"},"statusCheckRollup":[\#($0.element.1)]}"#
            }.joined(separator: ",")
            s.webURL = URL(string: "https://github.com/demo/demo"); s.foldout = .branches; s.showsPullRequests = true
            try? await Task.sleep(for: .seconds(2))
            s.pullRequestError = nil; s.pullRequests = try? JSONDecoder().decode([PullRequest].self, from: Data("[\(demo)]".utf8))
            await shot("13-pulls"); s.webURL = nil; s.showsPullRequests = false; s.foldout = nil
            s.selection = ["src/forecast.js"]
            await shot("1-changes")
            if let d = s.diff, let l = d.lines.first(where: { $0.kind == .add }) { s.toggle(lines: [l.id]) }
            await shot("2-partial")
            s.sideBySide = true; await shot("14-split"); s.sideBySide = false
            s.foldout = .repos; await shot("3-repos")
            s.foldout = .branches; await shot("4-branches")
            s.foldout = nil; s.sheet = .merge(.merge); await shot("5-merge")
            s.sheet = .clone; await shot("6-clone")
            s.sheet = nil; s.toggleAll(); if s.allCheck != .on { s.toggleAll() }
            s.summary = "Show a week of weather"; s.commitChanges(); await shot("7-committed")
            s.tab = .history; await shot("8-history")
            let list = s.tidyCommits
            s.sheet = .tidy(list, squash: list.first?.sha); await shot("15-tidy")
            if list.count == 3 {
                s.tidy(onto: list[1].sha == list[2].sha ? nil : list[2].sha, [RewriteGroup(commits: [list[1].sha, list[0].sha], message: "Show a week, with units")])
                await shot("16-tidied"); print("after tidy:", s.commits.map(\.subject))
                s.undoTidy(); await shot("17-undone"); print("after undo:", s.commits.map(\.subject))
            }
            if let b = s.branches.first(where: { $0.name == "feature/units" }) { s.integrate(b, .merge) }
            await shot("9-conflict")
            s.askAbort(); await shot("10-confirm")
            NSApp.terminate(nil)
        }
    }
}
#endif
