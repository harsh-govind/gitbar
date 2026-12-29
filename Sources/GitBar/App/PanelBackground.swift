import AppKit

final class PanelBackground: NSVisualEffectView {
    init() {
        super.init(frame: .zero)
        material = .popover
        state = .active
        blendingMode = .behindWindow
        maskImage = Self.mask(radius: Layout.panelRadius)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    private static func mask(radius: CGFloat) -> NSImage {
        let side = radius * 2 + 1
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
