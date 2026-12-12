import SwiftUI

struct RatingNote: View {
    let round: Round
    let result: LevelResult
    let width: CGFloat
    @Environment(\.sopaColors) private var palette
    var body: some View {
        if result.stars < 3 {
            let extra = max(0, result.moveCount - round.target)
            VStack(spacing: 3) {
                if extra > 0 {
                    Text(localized(extra == 1 ? "%d fewer move for 3 stars" : "%d fewer moves for 3 stars", extra))
                }
                if round.starLimit < 3 {
                    Text(localized(extra == 0 ? "Try without hints for 3 stars." : "You also need a run without hints."))
                }
            }
            .font(.rounded(width * 0.041))
            .foregroundStyle(palette.tint).multilineTextAlignment(.center)
            .frame(width: width * 0.86)
        }
    }
}

struct ChapterCelebration: View {
    let session: GameSession
    let layout: LayoutSize
    let progress: ChapterProgress
    let round: Round
    let result: LevelResult
    @Environment(\.sopaColors) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var fall = false
    private var w: CGFloat { layout.width }
    private var next: Int? {
        guard session.solvedCount < session.infos.count else { return nil }
        return session.latest
    }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: progress.chapter.title, back: session.openLevels) {
                RoundButton("Main menu", "house", layout.key, action: session.home)
            }
            ScrollView {
                VStack(spacing: w * 0.04) {
                    Image(systemName: progress.perfect ? "medal.fill" : "trophy.fill")
                        .font(.system(size: w * 0.21)).foregroundStyle(palette.gold)
                        .shadow(color: Color(rgb: 0xd27518), radius: 0, y: 4)
                    Text(localized(progress.perfect ? "Perfect chapter!" : "Chapter complete!"))
                        .font(.rounded(w * 0.083, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                    HStack {
                        Label("\(progress.solved)/\(progress.chapter.ids.count)", systemImage: "checkmark.circle.fill")
                        Spacer()
                        Label("\(progress.stars)/\(3 * progress.chapter.ids.count)", systemImage: "star.fill")
                    }.padding(w * 0.05)
                        .background(Block(color: .mint, radius: w * 0.05, depth: 4))
                    HStack {
                        Text(localized("Level %d", round.number))
                        Stars(count: result.stars, size: w * 0.05)
                    }
                    RatingNote(round: round, result: result, width: w)
                    UnlockNotice(messages: session.unlocks, width: w)
                    if let next {
                        let index = Campaign.pages[Campaign.page(for: next)].chapter
                        Label(localized("Continue with %@", localized(Campaign.chapters[index].title)), systemImage: "lock.open.fill")
                            .font(.rounded(w * 0.046)).foregroundStyle(palette.secondary)
                        ActionKey(title: localized("Play level %d", next), icon: "arrow.right", layout: layout) { session.play(next) }
                    } else {
                        ActionKey(title: "All levels solved!", icon: "house", layout: layout, action: session.home)
                    }
                    if !session.missing.isEmpty {
                        Button(action: session.collectStars) { Label("Collect stars", systemImage: "star.fill").frame(minHeight: 44) }
                    }
                }.frame(width: layout.panel).padding(.vertical, w * 0.065).frame(maxWidth: .infinity)
            }
        }
        .overlay {
            if !reduced {
                GeometryReader { geo in
                    ForEach(0..<18, id: \.self) { i in
                        let side = w * CGFloat(3 + i % 4) * 0.011
                        Block(color: [BlockColor.mint, .orange, .lilac][i % 3], radius: side / 4, depth: 3)
                            .frame(width: side, height: side)
                            .rotationEffect(.degrees(fall ? Double(i % 2 == 0 ? 260 : -290) : 0))
                            .position(x: geo.size.width * CGFloat(1 + i * 7 % 18) / 19,
                                      y: fall ? geo.size.height + 120 : -120)
                            .animation(.easeIn(duration: 1.15 + Double(i % 4) / 5).delay(Double(i % 6) / 8), value: fall)
                    }
                }.allowsHitTesting(false).accessibilityHidden(true).onAppear { fall = true }
            }
        }
    }
}
