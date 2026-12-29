import AppKit

enum MenuBarStatus: String, CaseIterable, Identifiable {
    case off, dot, count
    var id: String { rawValue }
    var label: String {
        switch self {
        case .off: "Icon only"
        case .dot: "Icon with a dot"
        case .count: "Icon with a count"
        }
    }
}

enum StatusIcon {
    /// The menu bar symbol, with a dot in the corner when something is waiting.
    static func image(dot: Bool) -> NSImage {
        let symbol = NSImage(systemSymbolName: "arrow.triangle.branch", accessibilityDescription: "GitBar") ?? NSImage()
        guard dot else { symbol.isTemplate = true; return symbol }
        let size = NSSize(width: symbol.size.width + 4, height: symbol.size.height)
        let image = NSImage(size: size, flipped: false) { _ in
            symbol.draw(at: .zero, from: .zero, operation: .sourceOver, fraction: 1)
            let r = NSRect(x: size.width - 6, y: 0, width: 6, height: 6)
            // A clear ring keeps the dot apart from the symbol.
            NSGraphicsContext.current?.compositingOperation = .clear
            NSBezierPath(ovalIn: r.insetBy(dx: -1.5, dy: -1.5)).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            NSColor.black.setFill()
            NSBezierPath(ovalIn: r).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "GitBar"
        return image
    }
}
