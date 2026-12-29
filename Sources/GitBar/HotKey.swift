import AppKit
import Carbon.HIToolbox

struct Shortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt32      // Carbon flags
    var key: String

    static let standard = Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: UInt32(controlKey | optionKey), key: "G")

    /// nil unless the event has a modifier that makes sense system-wide.
    init?(_ e: NSEvent) {
        let f = e.modifierFlags
        guard f.contains(.command) || f.contains(.control) || f.contains(.option) else { return nil }
        let names: [Int: String] = [kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓"]
        let name = names[Int(e.keyCode)] ?? e.charactersIgnoringModifiers?.uppercased() ?? ""
        guard !name.isEmpty else { return nil }
        keyCode = UInt32(e.keyCode); key = name
        modifiers = UInt32((f.contains(.command) ? cmdKey : 0) | (f.contains(.control) ? controlKey : 0)
            | (f.contains(.option) ? optionKey : 0) | (f.contains(.shift) ? shiftKey : 0))
    }
    init(keyCode: UInt32, modifiers: UInt32, key: String) { self.keyCode = keyCode; self.modifiers = modifiers; self.key = key }

    var label: String {
        let m = Int(modifiers)
        return (m & controlKey != 0 ? "⌃" : "") + (m & optionKey != 0 ? "⌥" : "") + (m & shiftKey != 0 ? "⇧" : "") + (m & cmdKey != 0 ? "⌘" : "") + key
    }

    /// The saved shortcut: the standard one until changed, nil once cleared.
    static var saved: Shortcut? {
        get {
            guard let d = UserDefaults.standard.data(forKey: "shortcut") else { return .standard }
            return try? JSONDecoder().decode(Shortcut.self, from: d)
        }
        set { UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) } ?? Data(), forKey: "shortcut") }
    }
}

/// One system-wide shortcut. Carbon's hot keys need no Accessibility permission.
@MainActor
final class HotKey {
    static let shared = HotKey()
    var action: () -> Void = {}
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?

    /// False when the system refuses it, usually because another app owns it.
    @discardableResult
    func register(_ s: Shortcut?) -> Bool {
        if let ref { UnregisterEventHotKey(ref); self.ref = nil }
        guard let s else { return true }
        if handler == nil {
            var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
                MainActor.assumeIsolated { HotKey.shared.action() }
                return noErr
            }, 1, &spec, nil, &handler)
        }
        let id = EventHotKeyID(signature: OSType(0x47425231), id: 1)
        return RegisterEventHotKey(s.keyCode, s.modifiers, id, GetApplicationEventTarget(), 0, &ref) == noErr
    }
}
