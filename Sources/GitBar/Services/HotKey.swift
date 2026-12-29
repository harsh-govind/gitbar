import Carbon.HIToolbox

@MainActor
final class HotKey {
    static let shared = HotKey()
    var action: () -> Void = {}
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?

    @discardableResult
    func register(_ s: Shortcut?) -> Bool {
        if let ref {
            UnregisterEventHotKey(ref)
            self.ref = nil
        }
        guard let s else { return true }
        if handler == nil {
            var spec = EventTypeSpec(
                eventClass: OSType(kEventClassKeyboard),
                eventKind: UInt32(kEventHotKeyPressed)
            )
            InstallEventHandler(
                GetApplicationEventTarget(),
                { _, _, _ in
                    MainActor.assumeIsolated { HotKey.shared.action() }
                    return noErr
                },
                1,
                &spec,
                nil,
                &handler
            )
        }
        let id = EventHotKeyID(signature: OSType(0x4742_5231), id: 1)
        return RegisterEventHotKey(s.keyCode, s.modifiers, id, GetApplicationEventTarget(), 0, &ref)
            == noErr
    }
}
