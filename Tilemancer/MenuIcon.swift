import AppKit

/// The little pictures beside the menu items — a screen outline with the part
/// the window will occupy filled in, the way Rectangle draws its menu.
///
/// They are drawn rather than shipped as assets so an icon can't fall out of
/// step with the placement: both read the same `ScreenRegion`. Every icon is a
/// template image, so macOS recolors it for light, dark and highlighted rows.
///
/// The whole screen is drawn, not just the part being filled: the destination
/// is opaque and the rest of the screen is left faint behind it, which is how
/// Rectangle's own artwork reads and why a glance at one is enough. A template
/// image is alpha only, so the faint part survives the recoloring macOS does
/// for a dark menu or a highlighted row.
///
/// Everything lands on whole points. At this size a rectangle on a fractional
/// edge is drawn as two rows of grey rather than one of black, which reads as a
/// smudge, and a grid whose lines round independently comes out visibly uneven.
/// So the drawing works in integers: edges are rounded before use, cells are
/// sized to divide evenly, and what is left over becomes the margin.
enum MenuIcon {

    /// Rectangle's menu image size, which is also what reads well next to a
    /// standard menu row.
    static let size = NSSize(width: 18, height: 12)

    /// The screen inside its border, in whole points. A region fills right up
    /// to the border, the way a maximized window meets the edge of a display.
    private static let inner = CGRect(x: 1, y: 1, width: 16, height: 10)

    /// How much of the screen is left showing behind the destination.
    private static let unoccupied: CGFloat = 0.35

    /// Space between the cells of a grid icon.
    private static let gutter: CGFloat = 1

    /// A screen with `unit` (a fraction of the screen, top-left origin) filled.
    static func region(_ unit: CGRect) -> NSImage {
        draw { _ in
            screen()
            fill(snapped(unit))
        }
    }

    /// A screen with one cell of a grid filled — the same lattice `grid` draws,
    /// so a cell icon and its submenu icon line up.
    static func cell(_ index: Int, columns: Int, rows: Int) -> NSImage {
        draw { _ in
            screen()
            let cells = lattice(columns: columns, rows: rows)
            guard index >= 0, index < cells.count else { return }
            fill(cells[index])
        }
    }

    /// A screen with an evenly inset region filled — a window that keeps a
    /// margin all the way round. Whole points on every side, which a fraction
    /// of the screen can't promise: 5% of a 16 point screen rounds up on one
    /// edge and down on the other, and the margin comes out lopsided.
    static func inset(_ points: CGFloat) -> NSImage {
        draw { _ in
            screen()
            fill(inner.insetBy(dx: points, dy: points))
        }
    }

    /// A screen with a region of a given size centered on it.
    static func centered(width: CGFloat, height: CGFloat) -> NSImage {
        draw { _ in
            screen()
            fill(CGRect(x: (inner.midX - width / 2).rounded(),
                        y: (inner.midY - height / 2).rounded(),
                        width: width,
                        height: height))
        }
    }

    /// A screen ruled into a grid, for the submenu that holds its cells: the
    /// Sixths icon is a 3x2, the Sixteenths icon a 4x4.
    ///
    /// The cells are cut out of a solid screen rather than drawn onto a faint
    /// one. Filling the cells instead makes a four column grid 80% black — the
    /// cells are three points wide and the gutters one, so it reads as a solid
    /// block someone has scratched rather than as four quarters. Cutting them
    /// out also hides the point that doesn't divide: it joins the border
    /// instead of leaving a pale strip down one side.
    static func grid(columns: Int, rows: Int) -> NSImage {
        draw { _ in
            let bounds = CGRect(origin: .zero, size: size).insetBy(dx: 0.5, dy: 0.5)
            let path = NSBezierPath(rect: bounds)
            NSColor.black.setFill()
            path.fill()
            NSColor.black.setStroke()
            path.lineWidth = 1
            path.stroke()

            for cell in lattice(columns: columns, rows: rows) { clear(cell) }
        }
    }

    /// Two windows stacked back to front — Tilemancer's cascade, and the same
    /// mark as the menu bar icon.
    static func cascade() -> NSImage {
        draw { _ in
            let back = CGRect(x: 1, y: 1, width: 11, height: 7)
            let front = CGRect(x: 6, y: 4, width: 11, height: 7)

            NSColor.black.withAlphaComponent(unoccupied).setFill()
            NSBezierPath(rect: back).fill()
            NSColor.black.setStroke()
            let outline = NSBezierPath(rect: back.insetBy(dx: 0.5, dy: 0.5))
            outline.lineWidth = 1
            outline.stroke()

            // A gap so the front window reads as being in front.
            NSGraphicsContext.current?.compositingOperation = .clear
            NSBezierPath(rect: front.insetBy(dx: -1, dy: -1)).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            fill(front)
        }
    }

    /// Two screens side by side with the destination one filled.
    static func display(_ direction: DisplayDirection) -> NSImage {
        draw { _ in
            let width: CGFloat = 7
            let left = CGRect(x: 0, y: 1, width: width, height: 10)
            let right = CGRect(x: size.width - width, y: 1, width: width, height: 10)

            for bounds in [left, right] { screen(bounds) }
            // Clear of its own frame, or the fill swallows the border and the
            // destination stops looking like a screen.
            let target = direction == .next ? right : left
            fill(target.insetBy(dx: 2, dy: 2))
        }
    }

    /// The shape itself: the largest rectangle of that ratio the icon can hold,
    /// drawn as an outline. No screen around it — an aspect ratio is about the
    /// window, not about where on the screen it sits — and an outline is what
    /// makes the proportions legible; a filled block of the same size reads as
    /// a blot.
    static func aspect(_ ratio: AspectRatio) -> NSImage {
        draw { _ in
            let area = CGRect(x: 1, y: 1, width: 16, height: 10)
            let width = min(area.width, (area.height * ratio.value).rounded())
            let height = min(area.height, (width / ratio.value).rounded())
            let shape = CGRect(x: (area.midX - width / 2).rounded(),
                               y: (area.midY - height / 2).rounded(),
                               width: width,
                               height: height)
            screen(shape)
        }
    }

    /// An SF Symbol, for the actions that describe a change rather than a place.
    static func symbol(_ name: String) -> NSImage {
        // A point smaller than the drawn icons are tall: a symbol's bounding
        // box includes ascender room the screens don't have, so matching the
        // numbers makes the symbols the taller of the two.
        let configuration = NSImage.SymbolConfiguration(pointSize: 11, weight: .regular)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) ?? NSImage(size: size)
        image.isTemplate = true
        return image
    }

    // MARK: - Drawing

    /// A fraction of the screen as whole points, rounded on its edges rather
    /// than its size so that neighbouring regions meet exactly and a region on
    /// the edge of the screen stays on it.
    private static func snapped(_ unit: CGRect) -> CGRect {
        let left = (inner.minX + unit.minX * inner.width).rounded()
        let right = (inner.minX + unit.maxX * inner.width).rounded()
        let top = (inner.minY + unit.minY * inner.height).rounded()
        let bottom = (inner.minY + unit.maxY * inner.height).rounded()
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    /// Equally sized cells with a gutter between them, centered in the screen.
    ///
    /// The cell size is whole points and every cell gets the same one, so a 3x3
    /// is visibly a 3x3; the points that don't divide go to the margin, where a
    /// half point of extra white is invisible.
    private static func lattice(columns: Int, rows: Int) -> [CGRect] {
        guard columns > 0, rows > 0 else { return [] }

        let width = ((inner.width - gutter * CGFloat(columns - 1)) / CGFloat(columns))
            .rounded(.down)
        let height = ((inner.height - gutter * CGFloat(rows - 1)) / CGFloat(rows))
            .rounded(.down)
        guard width >= 1, height >= 1 else { return [] }

        let spannedWidth = width * CGFloat(columns) + gutter * CGFloat(columns - 1)
        let spannedHeight = height * CGFloat(rows) + gutter * CGFloat(rows - 1)
        let originX = (inner.midX - spannedWidth / 2).rounded()
        let originY = (inner.midY - spannedHeight / 2).rounded()

        var cells: [CGRect] = []
        for row in 0..<rows {
            for column in 0..<columns {
                cells.append(CGRect(x: originX + (width + gutter) * CGFloat(column),
                                    y: originY + (height + gutter) * CGFloat(row),
                                    width: width,
                                    height: height))
            }
        }
        return cells
    }

    /// Flipped so the drawing handler shares the top-left origin that screen
    /// regions and the Accessibility API both use.
    private static func draw(_ body: @escaping (CGRect) -> Void) -> NSImage {
        let image = NSImage(size: size, flipped: true) { rect in
            body(rect)
            return true
        }
        image.isTemplate = true
        return image
    }

    /// The screen: faint inside, solid around the edge. The half point inset is
    /// where a one point stroke lands on the pixel instead of across two.
    private static func screen(_ rect: CGRect? = nil) {
        // Square corners, like Rectangle's artwork: a rounded corner at this
        // size is three grey pixels pretending to be a curve.
        let bounds = (rect ?? CGRect(origin: .zero, size: size)).insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(rect: bounds)

        NSColor.black.withAlphaComponent(unoccupied).setFill()
        path.fill()

        NSColor.black.setStroke()
        path.lineWidth = 1
        path.stroke()
    }

    /// The destination itself, at full strength against the faint screen.
    private static func fill(_ rect: CGRect) {
        NSColor.black.setFill()
        NSBezierPath(rect: rect).fill()
    }

    /// The reverse: a cell of screen left showing through a solid one.
    private static func clear(_ rect: CGRect) {
        NSGraphicsContext.current?.compositingOperation = .clear
        NSBezierPath(rect: rect).fill()
        NSGraphicsContext.current?.compositingOperation = .sourceOver
        NSColor.black.withAlphaComponent(unoccupied).setFill()
        NSBezierPath(rect: rect).fill()
    }
}
