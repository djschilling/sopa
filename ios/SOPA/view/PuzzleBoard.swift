import SwiftUI

struct BoardDrag {
    let horizontal: Bool
    let index: Int
    var distance: CGFloat = 0

    var shift: Shift { Shift(horizontal: horizontal, index: index, step: distance < 0 ? -1 : 1) }
    var fraction: CGFloat { min(1, abs(distance)) }
    var commits: Bool { fraction >= 0.29 }

    init?(start: CGPoint, translation: CGSize, size: CGFloat, count: Int) {
        let inset = size * 0.1
        let cell = size * 0.8 / CGFloat(count)
        horizontal = abs(translation.width) > abs(translation.height)
        let origin = horizontal ? start.y : start.x
        index = Int(floor((origin - inset) / cell))
        guard (0..<count).contains(index) else { return nil }
        update(translation, cell: cell)
    }

    mutating func update(_ translation: CGSize, cell: CGFloat) {
        distance = (horizontal ? translation.width : translation.height) / cell
    }
}

struct PuzzleBoard: View {
    @Environment(\.sopaColors) private var palette
    let round: Round
    let size: CGFloat
    var guide: Shift?
    var onMove: ((Shift) -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var touching = false
    @State private var drag: BoardDrag?
    @State private var returning: Shift?
    @State private var returnDistance: CGFloat = 0

    private var count: Int { round.level.tiles.count - 2 }
    private var cell: CGFloat { size * 0.8 / CGFloat(count) }

    var body: some View {
        let preview = drag?.fraction ?? returnDistance
        let revision = round.revision
        ZStack {
            BoardDrawing(tiles: round.level.tiles, flow: round.flow, solved: round.solved,
                         changedAt: round.changedAt, animate: !reduceMotion && onMove != nil,
                         shift: drag?.shift ?? returning ?? round.lastShift, revision: revision,
                         progress: CGFloat(revision) + preview, lift: drag == nil || reduceMotion ? 0 : 1)
                .animation(reduceMotion || round.lastShift == nil ? nil : .easeOut(duration: 0.15), value: revision)
            if let guide, drag == nil {
                let offset = (CGFloat(guide.index) + 0.5 - CGFloat(count) / 2) * cell
                RoundedRectangle(cornerRadius: cell * 0.14)
                    .fill(palette.gold.opacity(0.20))
                    .overlay {
                        RoundedRectangle(cornerRadius: cell * 0.14)
                            .strokeBorder(palette.ink, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    }
                    .frame(width: size * 0.69, height: cell)
                    .overlay {
                        Image(systemName: "arrow.right")
                            .font(.rounded(cell * 0.34, .heavy))
                            .foregroundStyle(palette.paper)
                            .frame(width: cell * 0.58, height: cell * 0.58)
                            .background(palette.ink, in: Circle())
                            .offset(x: cell * 0.54)
                    }
                    .rotationEffect(.degrees((guide.horizontal ? 0 : 90) + (guide.step < 0 ? 180 : 0)))
                    .offset(x: guide.horizontal ? 0 : offset, y: guide.horizontal ? offset : 0)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .gesture(slide, including: onMove != nil && !round.solved ? .all : .none)
        .onChange(of: touching) { _, active in
            if !active && drag != nil { cancel() }
        }
        .onChange(of: round.revision) { _, _ in
            drag = nil
            returning = nil
            returnDistance = 0
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(round.solved ? localized("Connected path") : localized("%d by %d puzzle", count, count))
        .accessibilityHint(guide?.instruction ?? localized("Slide a row or column to connect the gates"))
    }

    private var slide: some Gesture {
        DragGesture(minimumDistance: 6)
            .updating($touching) { _, active, _ in active = true }
            .onChanged { value in
                if drag == nil {
                    guard let next = BoardDrag(start: value.startLocation, translation: value.translation,
                                               size: size, count: count),
                          round.canSlide(horizontal: next.horizontal, index: next.index) else { return }
                    returning = nil
                    returnDistance = 0
                    drag = next
                    Feedback.shared.slide()
                } else {
                    drag?.update(value.translation, cell: cell)
                }
            }
            .onEnded { value in
                guard var current = drag else { return }
                current.update(value.translation, cell: cell)
                guard current.commits else { cancel(); return }
                drag = nil
                onMove?(current.shift)
            }
    }

    private func cancel() {
        guard let current = drag else { return }
        returning = current.shift
        returnDistance = current.fraction
        drag = nil
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { returnDistance = 0 }
    }
}

// One revision per committed move. A partially dragged line is already
// partway to that revision, so snapping animates just the remaining distance.
private struct BoardDrawing: View, Animatable {
    @Environment(\.sopaColors) private var palette
    let tiles: [[Tile]]
    let flow: FlowPath
    let solved: Bool
    let changedAt: Date
    let animate: Bool
    let shift: Shift?
    let revision: Int
    var progress: CGFloat
    var lift: CGFloat
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { .init(progress, lift) }
        set { progress = newValue.first; lift = newValue.second }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animate || flow.pipes.isEmpty)) { tick in
            let time = animate ? max(0, tick.date.timeIntervalSince(changedAt)) : 1
            Canvas { context, size in
                render(in: &context, side: size.width, time: time)
            }
        }
    }

    private func render(in context: inout GraphicsContext, side: CGFloat, time: Double) {
        let count = tiles.count - 2
        let cell = side * 0.8 / CGFloat(count)
        let inset = side * 0.1
        let board = CGRect(x: inset, y: inset, width: side * 0.8, height: side * 0.8)
        let rim = board.insetBy(dx: -side * 0.028, dy: -side * 0.028)
        context.fill(Path(roundedRect: rim.offsetBy(dx: 0, dy: side * 0.015), cornerRadius: side * 0.072),
                     with: .color(palette.rim.mix(with: .black, by: 0.19)))
        context.fill(Path(roundedRect: rim, cornerRadius: side * 0.072), with: .color(palette.rim))
        context.fill(Path(roundedRect: board.insetBy(dx: -4, dy: -4), cornerRadius: cell * 0.20),
                     with: .color(palette.tray))

        var tray = context
        tray.clip(to: Path(roundedRect: board, cornerRadius: cell * 0.15))
        let delta = min(1, max(-1, progress - CGFloat(revision))) * CGFloat(shift?.step ?? 0) * cell
        let pulse = animate ? (1 - cos(time * 6)) / 2 : 0.5
        let fill = animate ? max(0, (time - 0.10) / (solved ? 0.58 : 0.28)) : 1
        let glint = animate && fill >= 1
            ? ((time - 0.1) * 3.2).truncatingRemainder(dividingBy: Double(flow.pipes.count) + 1) : -1
        for x in 0..<count {
            for y in 0..<count {
                var origin = CGPoint(x: inset + CGFloat(x) * cell, y: inset + CGFloat(y) * cell)
                var wrap = CGSize.zero
                var raised = false
                if let shift, shift.index == (shift.horizontal ? y : x) {
                    raised = lift > 0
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
                let segment = flow.pipes[(x + 1) * tiles.count + y + 1]
                func paint(_ rect: CGRect, _ ctx: inout GraphicsContext) {
                    draw(tile, at: rect, in: ctx, raised: raised, segment: segment,
                         fill: fill * Double(flow.pipes.count), pulse: pulse, glint: glint)
                }
                paint(rect, &tray)
                if wrap != .zero {
                    let copy = rect.offsetBy(dx: wrap.width, dy: wrap.height)
                    if copy.intersects(board) { paint(copy, &tray) }
                }
            }
        }
        if let end = flow.outlet, lift == 0, fill >= 1 {
            let center = CGPoint(x: inset + end.x * cell, y: inset + end.y * cell)
            let radius = cell * (0.065 + 0.03 * pulse)
            let dot = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                              width: radius * 2, height: radius * 2))
            context.fill(dot, with: .color(palette.mint))
            context.stroke(dot, with: .color(palette.green), lineWidth: 1.5)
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
                let color = start ? palette.green : palette.violet
                func disk(_ radius: CGFloat, _ fill: Color) {
                    gate.fill(Path(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)),
                              with: .color(fill))
                }
                if solved && !start && time > 0.66 && time < 1 && animate {
                    let t = (time - 0.66) / 0.34
                    let radius = r * (1.2 + t * 1.3)
                    gate.stroke(Path(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)),
                                with: .color(palette.green.opacity(1 - t)), lineWidth: r * 0.18)
                }
                disk(r * 1.18, palette.paper)
                disk(r, color)
                if start {
                    var arrow = Path()
                    arrow.move(to: CGPoint(x: -r * 0.24, y: -r * 0.45))
                    arrow.addLine(to: CGPoint(x: r * 0.28, y: 0))
                    arrow.addLine(to: CGPoint(x: -r * 0.24, y: r * 0.45))
                    gate.stroke(arrow, with: .color(palette.paper),
                                style: StrokeStyle(lineWidth: r * 0.28, lineCap: .round, lineJoin: .round))
                } else {
                    disk(r * 0.58, palette.paper)
                    disk(r * 0.28, color)
                }
            }
        }
    }

    private func draw(_ tile: Tile, at rect: CGRect, in context: GraphicsContext,
                      raised: Bool, segment: FlowPath.Segment?, fill: Double, pulse: Double, glint: Double) {
        var g = context
        g.translateBy(x: rect.minX, y: rect.minY)
        g.scaleBy(x: rect.width / 100, y: rect.width / 100)
        let empty = tile.shortcut == "o"
        func layer(_ y: CGFloat, _ height: CGFloat, _ color: Color) {
            g.fill(Path(roundedRect: CGRect(x: 1, y: y, width: 98, height: height), cornerRadius: 14),
                   with: .color(color))
        }
        if raised {
            var shadow = g
            shadow.addFilter(.shadow(color: .black.opacity(0.34 * lift), radius: 3, x: 0, y: 4))
            shadow.fill(Path(roundedRect: CGRect(x: 2, y: 2, width: 96, height: 94), cornerRadius: 14),
                        with: .color(palette.tray))
            g.translateBy(x: 0, y: -4 * lift)
        }
        let face = empty ? palette.empty : palette.tile
        if palette.style == .transit {
            g.fill(Path(CGRect(x: 1, y: 1, width: 98, height: 98)), with: .color(face))
        } else {
            let edge = palette.style == .classic ? Color(rgb: empty ? 0xcca98a : 0xd8b287)
                                                 : face.mix(with: .black, by: 0.21)
            layer(1, 99, edge)
            layer(0, 94, face)
        }
        if palette.style == .wood {
            for i in 1...8 {
                let y = CGFloat(i * 10)
                var grain = Path()
                grain.move(to: CGPoint(x: 5, y: y))
                grain.addCurve(to: CGPoint(x: 95, y: y - 2), control1: CGPoint(x: 46, y: y + sin(y) * 11),
                               control2: CGPoint(x: 53, y: y - 5))
                g.stroke(grain, with: .color(palette.tray.opacity(0.17)), lineWidth: 1.4)
            }
        } else if palette.style == .gold {
            g.stroke(Path(roundedRect: CGRect(x: 5, y: 4, width: 90, height: 86), cornerRadius: 11),
                     with: .color(palette.gold.opacity(empty ? 0.22 : 0.68)), lineWidth: 1.7)
        }
        if empty {
            g.fill(Path(ellipseIn: CGRect(x: 45, y: 43, width: 10, height: 10)), with: .color(palette.sand))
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
        func stroke(_ path: Path, _ color: Color, _ width: CGFloat) {
            g.stroke(path, with: .color(color), lineWidth: width)
        }
        let transit = palette.style == .transit
        if transit {
            stroke(pipe, palette.pipe, 18)
        } else {
            stroke(pipe, palette.outline, 32)
            stroke(pipe, palette.pipe.mix(with: .black, by: 0.31), 28)
            stroke(pipe, palette.pipe, 23)
            stroke(pipe, palette.pipe.mix(with: .white, by: 0.38), 8)
        }
        if let segment {
            let amount = min(1, max(0, fill - Double(segment.index)))
            let water = segment.reversed ? pipe.trimmedPath(from: 1 - amount, to: 1)
                                         : pipe.trimmedPath(from: 0, to: amount)
            if transit {
                stroke(water, palette.water, 18)
            } else {
                stroke(water, palette.water.mix(with: .black, by: 0.32), 28)
                stroke(water, palette.water, 23)
                stroke(water, palette.highlight.opacity(0.76 + 0.24 * pulse), 9)
            }
            let head = glint - Double(segment.index)
            if head > 0 && head < 1.26 {
                let from = max(0, head - 0.26)
                let to = min(1, head)
                let ripple = segment.reversed ? pipe.trimmedPath(from: 1 - to, to: 1 - from)
                                               : pipe.trimmedPath(from: from, to: to)
                stroke(ripple, Color.white.opacity(0.72), 5)
            }
        } else if flow.incomplete {
            let outline = Path(roundedRect: CGRect(x: 4, y: 3, width: 92, height: 89), cornerRadius: 12)
            stroke(outline, palette.pipe.opacity(0.35 + pulse * 0.65), 5)
        }

        if transit {
            let stop = Path(ellipseIn: CGRect(x: 39, y: 39, width: 22, height: 22))
            g.fill(stop, with: .color(palette.paper))
            stroke(stop, palette.ink, 4)
        }
    }
}
