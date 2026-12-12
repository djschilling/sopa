import SwiftUI
import AVFoundation

extension Color {
    init(rgb: Int) {
        self.init(.sRGB, red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255, opacity: 1)
    }
}

enum Palette {
    static let cream = Color(rgb: 0xfff0d6)
    static let paper = Color(rgb: 0xfffbef)
    static let ink = Color(rgb: 0x3b2540)
    static let secondary = Color(rgb: 0x745660)
    static let sand = Color(rgb: 0xe6c6a9)
    static let orange = Color(rgb: 0xff7849)
    static let purple = Color(rgb: 0xd7c6ff)
    static let mint = Color(rgb: 0x56d8bd)
    static let gold = Color(rgb: 0xffb419)
    static let green = Color(rgb: 0x007968)
    static let violet = Color(rgb: 0x7540c9)
}

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

enum BlockColor {
    case ivory, orange, lilac, mint
    var face: Color {
        switch self {
        case .ivory: Palette.paper
        case .orange: Palette.orange
        case .lilac: Palette.purple
        case .mint: Palette.mint
        }
    }
    var edge: Color {
        switch self {
        case .ivory: Color(rgb: 0xcfa485)
        case .orange: Color(rgb: 0xcf482e)
        case .lilac: Color(rgb: 0xa091d2)
        case .mint: Color(rgb: 0x219c89)
        }
    }
}

struct Block: View {
    var color: BlockColor
    var radius: CGFloat
    var depth: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        shape.fill(color.edge)
            .offset(y: depth)
            .shadow(color: Palette.ink.opacity(0.10), radius: depth * 0.6, y: depth * 0.65)
            .overlay {
                shape.fill(color.face)
                shape.strokeBorder(.white.opacity(0.38), lineWidth: 2)
                    .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .center))
            }
    }
}

struct BlockButton: ButtonStyle {
    var color: BlockColor = .ivory
    var radius: CGFloat = 21
    var depth: CGFloat = 5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .foregroundStyle(Palette.ink)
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
        .accessibilityLabel(label)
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
                Text(title).lineLimit(1).minimumScaleFactor(0.75)
                Spacer()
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
    let count: Int
    let size: CGFloat
    var celebrate = false

    var body: some View {
        HStack(spacing: size * (celebrate ? 0.20 : 0.06)) {
            ForEach(0..<3) { i in
                Image(systemName: "star.fill")
                    .font(.rounded(size))
                    .foregroundStyle(i < count ? Palette.gold : Palette.sand)
                    .shadow(color: i < count ? Color(rgb: 0xde8416) : .clear, radius: 0, y: size * 0.055)
                    .rotationEffect(.degrees(celebrate ? Double(i - 1) * 12 : 0))
                    .scaleEffect(celebrate && i == 1 ? 1.23 : 1)
                    .offset(y: celebrate && i == 1 ? -size * 0.35 : 0)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) of 3 stars")
    }
}

// Short local effects use the ambient session, respecting the silent switch.
@MainActor
final class Feedback {
    static let shared = Feedback()
    private var players: [String: AVAudioPlayer] = [:]

    func play(win: Bool) {
        if UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true {
            if win { UINotificationFeedbackGenerator().notificationOccurred(.success) }
            else { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        }
        sound(win ? "Connected" : "Slide")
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
