import SwiftUI
import AVFoundation

extension Color {
    init(rgb: Int) {
        self.init(.sRGB, red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255, opacity: 1)
    }
}

struct Palette {
    let style: GameStyle
    let cream, paper, ink, secondary, sand: Color
    let orange, purple, mint, gold, green, violet: Color
    let rim, tray, tile, empty, pipe, water: Color

    init(_ style: GameStyle) {
        self.style = style
        let surface: (cream: Int, paper: Int, ink: Int, secondary: Int, sand: Int, tint: Int)
        let accent: (orange: Int, purple: Int, mint: Int, gold: Int, green: Int, violet: Int)
        let board: (rim: Int, tray: Int, tile: Int, empty: Int, pipe: Int, water: Int)
        switch style {
        case .classic:
            surface = (0xfff0d6, 0xfffbef, 0x3b2540, 0x745660, 0xe6c6a9, 0x007968)
            accent = (0xff7849, 0xd7c6ff, 0x56d8bd, 0xffb419, 0x007968, 0x7540c9)
            board = (0xecc6a3, 0xb1866b, 0xfff9e9, 0xf3dbbf, 0xff7849, 0x007968)
        case .pastel:
            surface = (0xffeff5, 0xfffaff, 0x452d54, 0x75526b, 0xe2c3da, 0x2a7084)
            accent = (0xffa4bd, 0xd2c7ff, 0x98e7dd, 0xffb43d, 0x15758a, 0x9146b7)
            board = (0xeccfe9, 0xbe93bd, 0xfffbff, 0xf3e2ef, 0xf56595, 0x188a9d)
        case .night:
            surface = (0x13182c, 0x29304d, 0xf7f5ff, 0xc3c6e1, 0x515c82, 0x56e5d7)
            accent = (0xb44142, 0x574496, 0x116c6d, 0xffca53, 0x4fe7d2, 0xc0a4ff)
            board = (0x424e7a, 0x12162b, 0x353f66, 0x252d4a, 0xff936a, 0x2ae0ce)
        case .wood:
            surface = (0xf9e4c3, 0xffefd7, 0x412519, 0x79523a, 0xc9986b, 0x266145)
            accent = (0xf79a50, 0xeebc84, 0xbacf9d, 0xffb016, 0x24674e, 0x89314c)
            board = (0xaf7144, 0x66371c, 0xf2c28f, 0xd59c66, 0xb84326, 0x126455)
        case .transit:
            surface = (0xeff4f7, 0xffffff, 0x102944, 0x47627a, 0xbbcfd9, 0x005cab)
            accent = (0xff8653, 0xadcbff, 0x64dec6, 0xffba21, 0x0065ba, 0xae1c57)
            board = (0xc3d3de, 0xb8cdda, 0xffffff, 0xebf2f6, 0xe84923, 0x0065ba)
        case .gold:
            surface = (0x211c1a, 0x39302c, 0xfff1cc, 0xe1caaa, 0x796244, 0xffda75)
            accent = (0x885018, 0x66442b, 0x495e48, 0xffcf59, 0x61edbf, 0xffbc58)
            board = (0xd9ac59, 0x392919, 0x59402a, 0x332921, 0xffc34d, 0x4ce0ad)
        }
        cream = Color(rgb: surface.cream)
        paper = Color(rgb: surface.paper)
        ink = Color(rgb: surface.ink)
        secondary = Color(rgb: surface.secondary)
        sand = Color(rgb: surface.sand)
        tint = Color(rgb: surface.tint)
        orange = Color(rgb: accent.orange)
        purple = Color(rgb: accent.purple)
        mint = Color(rgb: accent.mint)
        gold = Color(rgb: accent.gold)
        green = Color(rgb: accent.green)
        violet = Color(rgb: accent.violet)
        rim = Color(rgb: board.rim)
        tray = Color(rgb: board.tray)
        tile = Color(rgb: board.tile)
        empty = Color(rgb: board.empty)
        pipe = Color(rgb: board.pipe)
        water = Color(rgb: board.water)
    }

    let tint: Color
    var dark: Bool { style.dark }
    var outline: Color { dark ? .black.opacity(0.55) : tray }
    var highlight: Color { dark ? Color(rgb: 0xb9ffef) : Color(rgb: 0x7ef1d8) }
}

extension EnvironmentValues {
    @Entry var sopaColors = Palette(.classic)
}

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

enum BlockColor {
    case ivory, orange, lilac, mint
    func face(in palette: Palette) -> Color {
        switch self {
        case .ivory: palette.paper
        case .orange: palette.orange
        case .lilac: palette.purple
        case .mint: palette.mint
        }
    }

    func edge(in palette: Palette) -> Color {
        if palette.style != .classic {
            return face(in: palette).mix(with: .black, by: palette.dark ? 0.43 : 0.23)
        }
        switch self {
        case .ivory: return Color(rgb: 0xcfa485)
        case .orange: return Color(rgb: 0xcf482e)
        case .lilac: return Color(rgb: 0xa091d2)
        case .mint: return Color(rgb: 0x219c89)
        }
    }
}

struct Block: View {
    @Environment(\.sopaColors) private var palette
    var color: BlockColor
    var radius: CGFloat
    var depth: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        shape.fill(color.edge(in: palette))
            .offset(y: depth)
            .shadow(color: Color.black.opacity(palette.dark ? 0.28 : 0.1), radius: depth * 0.6, y: depth * 0.65)
            .overlay {
                shape.fill(color.face(in: palette))
                shape.strokeBorder(.white.opacity(palette.dark ? 0.18 : 0.38), lineWidth: 2)
                    .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .center))
            }
    }
}

struct BlockButton: ButtonStyle {
    @Environment(\.sopaColors) private var palette
    var color: BlockColor = .ivory
    var radius: CGFloat = 21
    var depth: CGFloat = 5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .foregroundStyle(palette.ink)
            .background(Block(color: color, radius: radius, depth: pressed ? 1 : depth))
            .contentShape(RoundedRectangle(cornerRadius: radius))
            .offset(y: pressed ? depth - 1 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.09), value: pressed)
    }
}

struct LayoutSize {
    let width: CGFloat
    let wide: Bool
    var panel: CGFloat { width * 0.84 }
    var key: CGFloat { max(44, width * 0.138) }
    var actionHeight: CGFloat { max(48, width * 0.188) }

    init(_ size: CGSize) {
        wide = size.width > size.height
        width = wide ? min(size.width * 0.48, size.height / 1.34, 590)
                     : min(size.width, size.height / 1.77, 630)
    }
}

struct RoundButton: View {
    let label: String
    let icon: String
    let side: CGFloat
    let action: () -> Void

    init(_ label: String, _ icon: String, _ side: CGFloat, action: @escaping () -> Void) {
        self.label = label
        self.icon = icon
        self.side = side
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.rounded(side * 0.40, .semibold))
                .frame(width: side, height: side)
        }
        .buttonStyle(BlockButton(radius: side / 2, depth: 4))
        .accessibilityLabel(localized(label))
    }
}

struct ActionKey: View {
    let title: String
    let icon: String
    let layout: LayoutSize
    var color: BlockColor = .orange
    var leading: String?
    var action: () -> Void

    var body: some View {
        let w = layout.width
        Button(action: action) {
            HStack(spacing: w * 0.03) {
                if let leading { Image(systemName: leading) }
                Text(localized(title)).lineLimit(1).minimumScaleFactor(0.65)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: icon)
            }
            .font(.rounded(w * 0.057, .heavy))
            .padding(.horizontal, w * 0.06)
            .frame(width: layout.panel, height: layout.actionHeight)
        }
        .buttonStyle(BlockButton(color: color, radius: w * 0.06))
    }
}

struct Stars: View {
    @Environment(\.sopaColors) private var palette
    let count: Int
    let size: CGFloat
    var celebrate = false
    var inactive: Color? = nil

    var body: some View {
        HStack(spacing: size * (celebrate ? 0.20 : 0.06)) {
            ForEach(0..<3) { i in
                Image(systemName: "star.fill")
                    .font(.rounded(size))
                    .foregroundStyle(i < count ? palette.gold : (inactive ?? palette.sand))
                    .shadow(color: i < count ? Color(rgb: 0xde8416) : .clear, radius: 0, y: size * 0.055)
                    .rotationEffect(.degrees(celebrate ? Double(i - 1) * 12 : 0))
                    .scaleEffect(celebrate && i == 1 ? 1.23 : 1)
                    .offset(y: celebrate && i == 1 ? -size * 0.35 : 0)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(localized("%d of 3 stars", count))
    }
}

// Short local effects use the ambient session, respecting the silent switch.
@MainActor
final class Feedback {
    static let shared = Feedback()
    private var players: [String: AVAudioPlayer] = [:]

    func slide() { sound("Slide") }

    func play(win: Bool) {
        if UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true {
            if win { UINotificationFeedbackGenerator().notificationOccurred(.success) }
            else { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        }
        sound("Snap")
        if win { sound("Connected") }
    }

    func countdown(_ seconds: Int) {
        if UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1 - CGFloat(seconds) * 0.12)
        }
        sound("Tick")
    }

    private func sound(_ name: String) {
        guard UserDefaults.standard.object(forKey: "sound") as? Bool ?? true else { return }
        if players[name] == nil, let clip = NSDataAsset(name: name) {
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
            players[name] = try? AVAudioPlayer(data: clip.data)
        }
        players[name]?.currentTime = 0
        players[name]?.play()
    }
}
