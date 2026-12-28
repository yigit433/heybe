import AppKit

/// Heybe's own mark: a saddlebag seen from the front, one strap over two
/// pouches. Drawn in code so it stays sharp and follows the menu bar's colors.
@MainActor enum HeybeMark {
    /// Filled pouches mean that at least one clipboard source is being watched.
    static func image(height: CGFloat = 16, filled: Bool) -> NSImage {
        let size = NSSize(width: height * 1.125, height: height)
        let image = NSImage(size: size, flipped: false) { _ in
            let transform = NSAffineTransform()
            transform.scale(by: height / 16)
            transform.concat()
            NSColor.black.set()
            strap.stroke()
            for x in [CGFloat(1), 10] { drawPouch(x: x, filled: filled) }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = AppIdentity.name
        return image
    }

    private static var strap: NSBezierPath {
        let path = NSBezierPath()
        path.lineWidth = 1.5; path.lineCapStyle = .round
        path.move(to: NSPoint(x: 4.5, y: 10))
        path.curve(to: NSPoint(x: 13.5, y: 10), controlPoint1: NSPoint(x: 4.5, y: 16), controlPoint2: NSPoint(x: 13.5, y: 16))
        return path
    }

    private static func drawPouch(x: CGFloat, filled: Bool) {
        let rect = NSRect(x: x, y: 1.25, width: 7, height: 9)
        let pouch = NSBezierPath(roundedRect: rect, xRadius: 2, yRadius: 2)
        if filled { pouch.fill() } else { pouch.lineWidth = 1.3; pouch.stroke() }
        // The flap is cut out of a filled pouch and drawn on an outlined one.
        let flap = NSBezierPath()
        flap.lineWidth = 1.1; flap.lineJoinStyle = .round
        flap.move(to: NSPoint(x: rect.minX, y: 7.4))
        flap.line(to: NSPoint(x: rect.midX, y: 5))
        flap.line(to: NSPoint(x: rect.maxX, y: 7.4))
        NSGraphicsContext.saveGraphicsState()
        if filled { NSGraphicsContext.current?.compositingOperation = .destinationOut }
        flap.stroke()
        NSGraphicsContext.restoreGraphicsState()
    }
}
