import SwiftUI

struct LetterBlocks: View {
    let width: CGFloat
    @Environment(\.sopaColors) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    private var colors: [Color] {
        switch palette.style {
        case .classic: [palette.orange, Color(rgb: 0xffce4d), palette.mint, Color(rgb: 0xc9b3ff)]
        case .night: [palette.pipe, palette.gold, palette.water, palette.violet]
        case .gold: [palette.gold, Color(rgb: 0xe9a543), Color(rgb: 0xffe6a3), palette.gold]
        case .wood: [palette.tile, palette.orange, palette.mint, palette.purple]
        default: [palette.orange, Color(rgb: 0xffd267), palette.mint, palette.purple]
        }
    }

    var body: some View {
        let unit = width / 500
        ZStack {
            Canvas { context, _ in
                context.scaleBy(x: unit, y: unit)
                for (x, y, radius, index) in [(126,54,14,2), (356,23,10,0), (30,259,8,3), (265,290,13,1)] {
                    let rect = CGRect(x: x-radius, y: y-radius, width: radius*2, height: radius*2)
                    context.fill(Path(ellipseIn: rect), with: .color(colors[index]))
                }
                for (x, y, rotation, index) in [(-12,86,0.2,0), (502,69,-1.34,3), (113,303,-2.0,2), (390,293,2.1,0)] {
                    var g = context
                    g.translateBy(x: CGFloat(x), y: CGFloat(y))
                    g.rotate(by: .radians(rotation))
                    g.scaleBy(x: 0.84, y: 0.84)
                    let rect = CGRect(x: -50, y: -50, width: 100, height: 100)
                    g.fill(Path(roundedRect: rect.offsetBy(dx: 0, dy: 8), cornerRadius: 22), with: .color(palette.rim))
                    g.fill(Path(roundedRect: rect, cornerRadius: 22), with: .color(palette.tile))
                    var arc = Path()
                    arc.move(to: CGPoint(x: 0, y: -50))
                    arc.addCurve(to: CGPoint(x: 50, y: 0), control1: CGPoint(x: 0, y: -16), control2: CGPoint(x: 14, y: 0))
                    g.stroke(arc, with: .color(palette.rim), lineWidth: 32)
                    g.stroke(arc, with: .color(index == 2 ? palette.water : colors[index]), lineWidth: 25)
                }
            }
            ForEach(0..<4, id: \.self) { i in
                let base = [-8.0, 3.2, -3.2, 6.3][i]
                let animated = floating && !reduceMotion
                let direction = i.isMultiple(of: 2) ? 1.0 : -1.0
                let face = colors[i]
                let block = RoundedRectangle(cornerRadius: 23 * unit, style: .continuous)
                Text(verbatim: ["S","O","P","A"][i])
                    .font(.rounded(82 * unit, .black))
                    .foregroundStyle(palette.dark ? palette.cream : palette.ink)
                    .frame(width: 106 * unit, height: 106 * unit)
                    .background(block.fill(face))
                    .background(block.fill(face.mix(with: .black, by: 0.21)).offset(y: 9 * unit))
                    .rotationEffect(.degrees(base + (animated ? direction * 2.4 : 0)))
                    .position(x: CGFloat([85, 195, 307, 415][i]) * unit,
                              y: CGFloat([157, 140, 162, 146][i]) * unit + (animated ? direction * 4 * unit : 0))
                    .animation(reduceMotion ? nil : .easeInOut(duration: 1.8).repeatForever(autoreverses: true)
                        .delay(Double(i) * 0.16), value: floating)
            }
        }
        .frame(width: width, height: width * 0.744)
        .clipped()
        .onAppear { floating = !reduceMotion }
        .onChange(of: reduceMotion) { _, value in floating = !value }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("SOPA")
    }
}
