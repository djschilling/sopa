import SwiftUI

struct PuzzleBoard: View {
    let round: Round
    let size: CGFloat
    var guide = false
    var onMove: ((Shift) -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let grid = round.level.tiles
        let count = grid.count - 2
        let cell = size * 0.8 / CGFloat(count)
        let moves = round.moves
        ZStack {
            BoardDrawing(tiles: grid, solved: round.solved, shift: round.lastShift,
                         moves: moves, progress: Double(moves))
                .animation(reduceMotion || moves == 0 ? nil : .easeOut(duration: 0.16), value: moves)
            if guide {
                let row = RoundedRectangle(cornerRadius: cell * 0.12)
                row.fill(Palette.orange.opacity(0.19))
                    .overlay(row.strokeBorder(Palette.orange, style: StrokeStyle(lineWidth: 2, dash: [6, 5])))
                    .overlay {
                        HStack(spacing: cell * 0.15) {
                            ForEach(0..<3) { _ in
                                Image(systemName: "chevron.left").font(.rounded(cell * 0.29, .heavy))
                            }
                        }.foregroundStyle(Color(rgb: 0xba3e19))
                    }
                    .frame(width: size * 0.8, height: cell)
                    .offset(y: -cell / 2)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 12).onEnded { value in
            let dx = value.translation.width, dy = value.translation.height
            guard max(abs(dx), abs(dy)) >= min(28, cell * 0.29) else { return }
            let horizontal = abs(dx) > abs(dy)
            let start = horizontal ? value.startLocation.y : value.startLocation.x
            let index = Int(floor((start - size * 0.1) / cell))
            guard (0..<count).contains(index) else { return }
            let shift = Shift(horizontal: horizontal, index: index, step: (horizontal ? dx : dy) > 0 ? 1 : -1)
            onMove?(shift)
        })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(round.solved ? "Connected path" : "\(count) by \(count) puzzle")
        .accessibilityHint(guide ? "Swipe left on the second row" : "Slide a row or column to connect the gates")
    }
}

// Level files use column-major coordinates with a one-cell ring for the gates.
// Animate the new row from its previous position and wrap it inside the tray.
private struct BoardDrawing: View, Animatable {
    let tiles: [[Tile]]
    let solved: Bool
    let shift: Shift?
    let moves: Int
    var progress: Double
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let count = tiles.count - 2
            let side = size.width
            let cell = side * 0.8 / CGFloat(count)
            let inset = side * 0.1
            let board = CGRect(x: inset, y: inset, width: side * 0.8, height: side * 0.8)
            let rim = board.insetBy(dx: -side * 0.028, dy: -side * 0.028)
            context.fill(Path(roundedRect: rim.offsetBy(dx: 0, dy: side * 0.015), cornerRadius: side * 0.072),
                         with: .color(Color(rgb: 0xd0a079)))
            context.fill(Path(roundedRect: rim, cornerRadius: side * 0.072), with: .color(Color(rgb: 0xecc6a3)))
            context.fill(Path(roundedRect: board.insetBy(dx: -4, dy: -4), cornerRadius: cell * 0.20),
                         with: .color(Color(rgb: 0xb1866b)))

            var tray = context
            tray.clip(to: Path(roundedRect: board, cornerRadius: cell * 0.15))
            for x in 0..<count {
                for y in 0..<count {
                    var origin = CGPoint(x: inset + CGFloat(x) * cell, y: inset + CGFloat(y) * cell)
                    var wrap = CGSize.zero
                    if let shift, shift.index == (shift.horizontal ? y : x) {
                        let delta = max(-1, min(0, progress - Double(moves))) * Double(shift.step) * cell
                        if shift.horizontal {
                            origin.x += delta
                            wrap.width = delta > 0 ? -board.width : board.width
                        } else {
                            origin.y += delta
                            wrap.height = delta > 0 ? -board.height : board.height
                        }
                    }
                    let rect = CGRect(origin: origin, size: CGSize(width: cell, height: cell))
                    let tile = tiles[x + 1][y + 1]
                    draw(tile, at: rect, in: tray)
                    if wrap != .zero {
                        let copy = rect.offsetBy(dx: wrap.width, dy: wrap.height)
                        if copy.intersects(board) { draw(tile, at: copy, in: tray) }
                    }
                }
            }

            for x in tiles.indices {
                for y in tiles[x].indices {
                    let tile = tiles[x][y]
                    guard tile.tileType == .START || tile.tileType == .FINISH else { continue }
                    let center = CGPoint(x: inset + min(board.width, max(0, (CGFloat(x) - 0.5) * cell)),
                                         y: inset + min(board.height, max(0, (CGFloat(y) - 0.5) * cell)))
                    var gate = context
                    gate.translateBy(x: center.x, y: center.y)
                    gate.rotate(by: .degrees(x == 0 ? 0 : y == 0 ? 90 : x == count + 1 ? 180 : -90))
                    let r = side * 0.044
                    let start = tile.tileType == .START
                    let color = start ? Palette.green : Palette.violet
                    func disk(_ radius: CGFloat, _ fill: Color) {
                        gate.fill(Path(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)),
                                  with: .color(fill))
                    }
                    disk(r * 1.18, Palette.paper)
                    disk(r, color)
                    if start {
                        var arrow = Path()
                        arrow.move(to: CGPoint(x: -r * 0.24, y: -r * 0.45))
                        arrow.addLine(to: CGPoint(x: r * 0.28, y: 0))
                        arrow.addLine(to: CGPoint(x: -r * 0.24, y: r * 0.45))
                        gate.stroke(arrow, with: .color(Palette.paper),
                                    style: StrokeStyle(lineWidth: r * 0.28, lineCap: .round, lineJoin: .round))
                    } else {
                        disk(r * 0.58, Palette.paper)
                        disk(r * 0.28, color)
                    }
                }
            }
        }
    }

    private func draw(_ tile: Tile, at rect: CGRect, in context: GraphicsContext) {
        var g = context
        g.translateBy(x: rect.minX, y: rect.minY)
        g.scaleBy(x: rect.width / 100, y: rect.width / 100)
        let empty = tile.shortcut == "o"
        func layer(_ y: CGFloat, _ height: CGFloat, _ color: Color) {
            g.fill(Path(roundedRect: CGRect(x: 1, y: y, width: 98, height: height), cornerRadius: 14),
                   with: .color(color))
        }
        layer(1, 99, Color(rgb: empty ? 0xcca98a : 0xd8b287))
        layer(0, 94, Color(rgb: empty ? 0xf3dbbf : 0xfff9e9))
        if empty {
            g.fill(Path(ellipseIn: CGRect(x: 45, y: 43, width: 10, height: 10)), with: .color(Palette.sand))
            return
        }
        let ends = [(tile.top, CGPoint(x: 50, y: 0)), (tile.bottom, CGPoint(x: 50, y: 100)),
                    (tile.left, CGPoint(x: 0, y: 50)), (tile.right, CGPoint(x: 100, y: 50))]
            .filter { $0.0 }.map { $0.1 }
        guard ends.count == 2 else { return }
        var pipe = Path()
        pipe.move(to: ends[0])
        if ends[0].x != ends[1].x && ends[0].y != ends[1].y {
            pipe.addArc(tangent1End: CGPoint(x: 50, y: 50), tangent2End: ends[1], radius: 40)
        }
        pipe.addLine(to: ends[1])
        g.stroke(pipe, with: .color(Color(rgb: 0xb1856c)), lineWidth: 32)
        g.stroke(pipe, with: .color(Color(rgb: solved ? 0x00554e : 0xbf3d19)), lineWidth: 28)
        g.stroke(pipe, with: .color(solved ? Palette.green : Palette.orange), lineWidth: 23)
        g.stroke(pipe, with: .color(Color(rgb: solved ? 0x3cc9a5 : 0xffb27b)), lineWidth: 8)
    }
}
