import SwiftUI

struct BlitzIntro: View {
    let session: GameSession
    let layout: LayoutSize
    @AppStorage("sopa.blitz.intro") private var seen = false
    @Environment(\.sopaColors) private var palette
    @State private var count = 3
    private var w: CGFloat { layout.width }

    var body: some View {
        VStack {
            TopBar(layout: layout, title: "SOPA Blitz", back: session.home) { SoundKey(layout: layout) }
            Spacer()
            if !seen {
                ScrollView {
                    VStack(spacing: w * 0.065) {
                        Image(systemName: "bolt.fill").font(.system(size: w * 0.17)).foregroundStyle(palette.gold)
                        Text("Beat the clock").font(.rounded(w * 0.08, .heavy))
                        VStack(alignment: .leading, spacing: w * 0.055) {
                            Label("Start with 20 seconds. Each solved board adds time, up to 35 seconds.", systemImage: "timer")
                            Label("Hit the target in a row to multiply points up to ×5.", systemImage: "flame.fill")
                            Label("Extra moves or a restart break the combo.", systemImage: "arrow.counterclockwise")
                        }.font(.rounded(w * 0.045)).fixedSize(horizontal: false, vertical: true)
                        ActionKey(title: "Start Blitz", icon: "play.fill", layout: layout) { seen = true }
                    }.frame(width: layout.panel).padding(.vertical, w * 0.06).frame(maxWidth: .infinity)
                }
            } else {
                Text(count > 0 ? String(count) : localized("Go!"))
                    .font(.rounded(w * 0.36, .heavy))
                    .foregroundStyle(palette.tint)
                    .contentTransition(.numericText(countsDown: true))
                    .task(id: session.isActive) {
                        guard session.isActive else { return }
                        do {
                            for n in (0...3).reversed() {
                                count = n
                                try await Task.sleep(for: .milliseconds(n == 0 ? 420 : 850))
                            }
                            if case .blitzIntro = session.screen { session.startTimed() }
                        } catch { return }
                    }
            }
            Spacer()
        }
    }
}
