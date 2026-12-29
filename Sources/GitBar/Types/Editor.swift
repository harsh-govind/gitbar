import AppKit

struct Editor: Identifiable, Hashable {
    let id: String
    let name: String

    var appURL: URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) }
}
