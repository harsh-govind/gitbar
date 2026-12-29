import AppKit
import Carbon.HIToolbox

struct Shortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt32
    var key: String

    static let standard = Shortcut(
        keyCode: UInt32(kVK_ANSI_G),
        modifiers: UInt32(controlKey | optionKey),
        key: "G"
    )

    init?(_ e: NSEvent) {
        let f = e.modifierFlags
        guard f.contains(.command) || f.contains(.control) || f.contains(.option) else {
            return nil
        }
        let names: [Int: String] = [
            kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_LeftArrow: "←",
            kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        ]
        let name = names[Int(e.keyCode)] ?? e.charactersIgnoringModifiers?.uppercased() ?? ""
        guard !name.isEmpty else { return nil }
        keyCode = UInt32(e.keyCode)
        key = name
        modifiers = UInt32(
            (f.contains(.command) ? cmdKey : 0) | (f.contains(.control) ? controlKey : 0)
                | (f.contains(.option) ? optionKey : 0) | (f.contains(.shift) ? shiftKey : 0)
        )
    }
    init(keyCode: UInt32, modifiers: UInt32, key: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.key = key
    }

    var label: String {
        let m = Int(modifiers)
        return (m & controlKey != 0 ? "⌃" : "") + (m & optionKey != 0 ? "⌥" : "")
            + (m & shiftKey != 0 ? "⇧" : "") + (m & cmdKey != 0 ? "⌘" : "") + key
    }

    static var saved: Shortcut? {
        get {
            guard let data: Data = Preferences.value(.shortcut) else { return .standard }
            return try? JSONDecoder().decode(Shortcut.self, from: data)
        }
        set {
            let data = newValue.flatMap { try? JSONEncoder().encode($0) }
            Preferences.set(data ?? Data(), for: .shortcut)
        }
    }
}
