import SwiftUI

struct LevelComplete: View {
    @Environment(\.sopaColors) private var palette
    let session: GameSession
    let layout: LayoutSize
    let round: Round
    let result: LevelResult
    private var w: CGFloat { layout.width }
    private var next: Int? { session.nextLevel(after: round) }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: localized("Level %d", round.number), back: session.showLevels) {
                SoundKey(layout: layout)
            }
            if layout.wide {
                HStack {
                    PuzzleBoard(round: round, size: w * 0.89)
                    ScrollView { VStack(spacing: w * 0.065) { message; actions }.padding(.vertical, w * 0.05) }
                }.frame(maxHeight: .infinity)
            } else {
                Spacer(minLength: w * 0.06)
                message
                PuzzleBoard(round: round, size: w * (session.unlocks.isEmpty && result.stars == 3 ? 0.60 : 0.44)).padding(.top, w * 0.04)
                Spacer(minLength: w * 0.04)
                actions
                Spacer(minLength: 5)
            }
        }
    }

    private var message: some View {
        VStack(spacing: w * 0.025) {
            Stars(count: result.stars, size: w * 0.136, celebrate: true)
                .padding(.bottom, w * 0.046)
            Text(localized(next == nil ? "All levels solved!" : "Connected!"))
                .lineLimit(1).minimumScaleFactor(0.8)
                .font(.rounded(w * (next == nil ? 0.09 : 0.115), .heavy))
            let format = result.moveCount == 1 ? "%d move · Target %d" : "%d moves · Target %d"
            let score = localized(format, result.moveCount, round.target)
            let hints = round.hintedPositions.count
            let detail = localized(hints == 1 ? "%d hint" : "%d hints", hints)
            Text(hints == 0 ? score : "\(score) · \(detail)")
                .font(.rounded(w * 0.048, .semibold)).foregroundStyle(palette.secondary)
                .lineLimit(1).minimumScaleFactor(0.8)
            RatingNote(round: round, result: result, width: w)
            UnlockNotice(messages: session.unlocks, width: w)
        }
    }

    private var actions: some View {
        VStack(spacing: w * 0.04) {
            ActionKey(title: next.map { localized("Level %d", $0) } ?? "Main menu",
                      icon: next == nil ? "house" : "arrow.right", layout: layout) {
                if let next { session.play(next) } else { session.home() }
            }
            HStack {
                Button(action: session.showLevels) { Label("Levels", systemImage: "square.grid.2x2") }
                Spacer()
                Button { session.play(round.number) } label: { Label("Replay", systemImage: "arrow.counterclockwise") }
            }
            .buttonStyle(.plain)
            .font(.rounded(w * 0.047))
            .frame(width: w * 0.76, height: 44)
        }
    }
}

struct TimedResult: View {
    @Environment(\.sopaColors) private var palette
    let session: GameSession
    let layout: LayoutSize
    let result: JustPlayResult
    let record: Bool
    private var w: CGFloat { layout.width }
    private var title: String { record ? "New high score" : "Game over" }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: "SOPA Blitz", back: session.home) { SoundKey(layout: layout) }
            if layout.wide {
                HStack(spacing: 0) {
                    score.frame(width: w)
                    VStack(spacing: w * 0.10) { stats; actions }.frame(width: w)
                }.frame(maxHeight: .infinity)
            } else {
                Spacer(minLength: 0)
                score
                Spacer(minLength: 0)
                stats
                Spacer(minLength: 0)
                actions
                Spacer(minLength: 6)
            }
        }
    }

    private var score: some View {
        VStack(spacing: w * 0.015) {
            Image(systemName: record ? "trophy.fill" : "timer")
                .font(.rounded(w * 0.135))
                .foregroundStyle(record == false ? palette.secondary : palette.gold)
                .shadow(color: palette.sand, radius: 0, y: w * 0.012)
                .background {
                    if record { Confetti(width: w) }
                }
                .padding(.bottom, w * 0.042)
                .accessibilityHidden(true)
            Text(localized(title)).font(.rounded(w * 0.098, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
            Text(String(result.score)).font(.rounded(w * 0.225, .heavy))
                .foregroundStyle(palette.dark ? palette.gold : Color(rgb: 0xc8441e))
                .lineLimit(1).minimumScaleFactor(0.42)
            Text("Points").font(.rounded(w * 0.047))
        }.frame(width: w * 0.92)
    }

    private var stats: some View {
        VStack(spacing: w * 0.031) {
            HStack {
                statistic("Solved", String(result.levelCount - 1))
                statistic("Perfect", String(session.blitzStats.perfect))
                statistic("Best score", String(session.bestScore))
            }
            HStack {
                statistic("Top combo", "×\(session.blitzStats.peak)")
                statistic("Time gained", localized("+%d s", session.blitzStats.bonus))
            }
            if !record {
                let difference = session.bestScore - result.score + 1
                Text(localized(difference == 1 ? "%d point to a new record" : "%d points to a new record", difference))
                    .font(.rounded(w * 0.041)).foregroundStyle(palette.tint)
            }
        }
        .padding(.vertical, w * 0.036).frame(width: layout.panel)
        .background(Block(color: .ivory, radius: w * 0.06, depth: 4))
    }

    private func statistic(_ key: String, _ value: String) -> some View {
        VStack(spacing: 1) {
            Text(localized(key)).font(.rounded(w * 0.039)).foregroundStyle(palette.secondary)
                .lineLimit(1).minimumScaleFactor(0.72)
            Text(value).font(.rounded(w * 0.056, .heavy))
        }.frame(maxWidth: .infinity)
    }

    private var actions: some View {
        VStack(spacing: w * 0.04) {
            ActionKey(title: "Play again", icon: "arrow.counterclockwise", layout: layout,
                      action: session.prepareBlitz)
            ShareLink(item: localized("I solved %d puzzles and scored %d points in SOPA Blitz!", result.levelCount - 1, result.score)) {
                Label("Share score", systemImage: "square.and.arrow.up").frame(minHeight: 44)
            }
        }.buttonStyle(.plain)
    }
}

private struct Confetti: View {
    @Environment(\.sopaColors) private var palette
    let width: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var burst = false

    var body: some View {
        let colors = [palette.mint, palette.orange, palette.violet, palette.gold]
        ZStack {
            ForEach(0..<14, id: \.self) { i in
                let side: CGFloat = i.isMultiple(of: 2) ? -1 : 1
                let y = CGFloat(i / 2 - 3) * 0.036
                let x = 0.17 + CGFloat((i * 3) % 5) * 0.035
                RoundedRectangle(cornerRadius: width * 0.006)
                    .fill(colors[i % colors.count])
                    .frame(width: width * 0.017, height: width * 0.034)
                    .rotationEffect(.degrees(Double(i * 53) + (burst ? 180 : 0)))
                    .offset(x: side * width * x, y: y * width)
            }
        }
        .scaleEffect(burst ? 1 : 0.28)
        .opacity(burst ? 1 : 0)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.6)) { burst = true }
        }
        .accessibilityHidden(true)
    }
}
