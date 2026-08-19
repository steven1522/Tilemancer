import Foundation
import CoreGraphics

/// Turns "N windows on this screen" into N non-overlapping rects.
///
/// Small counts use a hand-picked table so the result is predictable and matches
/// what people already expect from halves/thirds/quarters; larger counts fall
/// back to a grid sized so each cell lands near a 16:10 aspect. Portrait
/// displays transpose the table entry so a tall screen stacks rather than
/// slivers.
enum TileGrid {

    /// Space left around the outside of the tiled area.
    static let outerMargin: CGFloat = 8
    /// Space between adjacent windows.
    static let innerGap: CGFloat = 8

    /// Preferred (columns, rows) for `count` windows on a screen of `size`.
    static func shape(for count: Int, on size: CGSize) -> (columns: Int, rows: Int) {
        guard count > 1 else { return (1, 1) }

        let table: [Int: (Int, Int)] = [
            2: (2, 1), 3: (3, 1),
            4: (2, 2), 5: (3, 2), 6: (3, 2), 7: (4, 2), 8: (4, 2),
            9: (3, 3), 10: (4, 3), 11: (4, 3), 12: (4, 3),
        ]

        if let entry = table[count] {
            let isLandscape = size.width >= size.height
            return isLandscape ? entry : (entry.1, entry.0)
        }

        // Solve rows for cell aspect ~= 1.6:
        //   (W / cols) / (H / rows) = 1.6  and  cols * rows ~= count
        //   => rows = sqrt(1.6 * count * H / W)
        let targetAspect = 1.6
        let ratio = Double(size.height) / Double(max(size.width, 1))
        let rows = max(1, Int((targetAspect * Double(count) * ratio).squareRoot().rounded()))
        let columns = Int((Double(count) / Double(rows)).rounded(.up))
        return (columns, rows)
    }

    /// Divides `bounds` into a grid of identically sized cells, at least
    /// `minimumCount` of them, reading left-to-right then top-to-bottom.
    ///
    /// Unlike `slots(count:in:)` this never stretches a short row — it returns
    /// `columns * rows` cells and lets the caller leave the tail empty. That is
    /// what makes 5 windows land in an even 3x2 rather than a row of 3 above a
    /// row of 2 double-width windows.
    static func uniformSlots(minimumCount: Int, in bounds: CGRect) -> [CGRect] {
        guard minimumCount > 0 else { return [] }

        let area = bounds.insetBy(dx: outerMargin, dy: outerMargin)
        guard area.width > 0, area.height > 0 else { return [] }

        let (columns, rows) = shape(for: minimumCount, on: area.size)
        let cellWidth = (area.width - innerGap * CGFloat(columns - 1)) / CGFloat(columns)
        let cellHeight = (area.height - innerGap * CGFloat(rows - 1)) / CGFloat(rows)

        var result: [CGRect] = []
        for row in 0..<rows {
            for column in 0..<columns {
                result.append(CGRect(x: (area.minX + (cellWidth + innerGap) * CGFloat(column)).rounded(),
                                     y: (area.minY + (cellHeight + innerGap) * CGFloat(row)).rounded(),
                                     width: cellWidth.rounded(),
                                     height: cellHeight.rounded()))
            }
        }
        return result
    }

    /// Lays `count` slots into `bounds`, reading left-to-right then top-to-bottom.
    ///
    /// Rows are balanced rather than ragged: 5 windows become a row of 3 above a
    /// row of 2, each row filling the full width, so no gap is ever left dangling.
    static func slots(count: Int, in bounds: CGRect) -> [CGRect] {
        guard count > 0 else { return [] }

        let area = bounds.insetBy(dx: outerMargin, dy: outerMargin)
        guard area.width > 0, area.height > 0 else { return [] }

        let rows = shape(for: count, on: area.size).rows
        var perRow = Array(repeating: count / rows, count: rows)
        for index in 0..<(count % rows) { perRow[index] += 1 }

        let rowHeight = (area.height - innerGap * CGFloat(rows - 1)) / CGFloat(rows)

        var result: [CGRect] = []
        for (rowIndex, columns) in perRow.enumerated() where columns > 0 {
            let y = area.minY + (rowHeight + innerGap) * CGFloat(rowIndex)
            let columnWidth = (area.width - innerGap * CGFloat(columns - 1)) / CGFloat(columns)

            for column in 0..<columns {
                let x = area.minX + (columnWidth + innerGap) * CGFloat(column)
                result.append(CGRect(x: x.rounded(),
                                     y: y.rounded(),
                                     width: columnWidth.rounded(),
                                     height: rowHeight.rounded()))
            }
        }
        return result
    }
}
