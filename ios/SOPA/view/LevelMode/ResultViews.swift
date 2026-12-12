import SwiftUI

struct LevelComplete: View {
    let session: GameSession
    let layout: LayoutSize
    let round: Round
    let result: LevelResult
    private var w: CGFloat { layout.width }
    private var last: Bool { result.levelId == session.infos.last?.levelId }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: "Level \(result.levelId)", back: session.showLevels) {
                SoundKey(layout: layout)
            }
            if layout.wide {
                HStack {
                    PuzzleBoard(round: round, size: w * 0.89)
                    VStack(spacing: w * 0.09) { message; actions }
                }.frame(maxHeight: .infinity)
            } else {
                Spacer(minLength: w * 0.06)
                message
                PuzzleBoard(round: round, size: w * 0.6).padding(.top, w * 0.04)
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
            Text(last ? "All levels solved!" : "Connected!")
                .font(.rounded(w * (last ? 0.09 : 0.115), .heavy))
            let unit = result.moveCount == 1 ? "move" : "moves"
            Text("\(result.moveCount) \(unit) · Target \(round.target)")
                .font(.rounded(w * 0.048, .semibold)).foregroundStyle(Palette.secondary)
        }
    }

    private var actions: some View {
        VStack(spacing: w * 0.04) {
            ActionKey(title: last ? "Main menu" : "Level \(result.levelId + 1)",
                      icon: last ? "house" : "arrow.right", layout: layout) {
                if last { session.home() } else { session.play(result.levelId + 1) }
            }
            HStack {
                Button(action: session.showLevels) { Label("Levels", systemImage: "square.grid.2x2") }
                Spacer()
                Button { session.play(result.levelId) } label: { Label("Replay", systemImage: "arrow.counterclockwise") }
            }
            .buttonStyle(.plain)
            .font(.rounded(w * 0.047))
            .frame(width: w * 0.76, height: 44)
        }
    }
}

struct TimedResult: View {
    let session: GameSession
    let layout: LayoutSize
    let result: JustPlayResult
    // nil denotes the intermediate result between rounds.
    let record: Bool?
    private var w: CGFloat { layout.width }
    private var title: String {
        switch record {
        case .none: "Level \(result.levelCount) complete"
        case true: "New high score"
        default: "Game over"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: "Just Play", back: session.home) { SoundKey(layout: layout) }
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
            Image(systemName: record == nil ? "star.fill" : record == true ? "trophy.fill" : "timer")
                .font(.rounded(w * 0.204))
                .foregroundStyle(record == false ? Palette.secondary : Palette.gold)
                .shadow(color: Palette.sand, radius: 0, y: w * 0.012)
                .background {
                    if record == true { Confetti(width: w) }
                }
                .padding(.bottom, w * 0.042)
                .accessibilityHidden(true)
            Text(title).font(.rounded(w * 0.098, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
            Text(String(result.score)).font(.rounded(w * 0.30, .heavy))
                .foregroundStyle(Color(rgb: 0xe45a2c))
                .lineLimit(1).minimumScaleFactor(0.42)
            Text("Points").font(.rounded(w * 0.047))
        }.frame(width: w * 0.92)
    }

    @ViewBuilder private var stats: some View {
        if record == nil {
            HStack(spacing: 0) {
                bonus("Score", "+\(result.score - result.lastScore)")
                bonus("Time left", "\(result.leftTime)s")
                bonus("Bonus", "+\(result.extraTime)s")
            }
            .frame(width: layout.panel, height: w * 0.23)
            .background(Block(color: .ivory, radius: w * 0.06, depth: 4))
        } else {
            Text("Level \(result.levelCount) reached")
                .foregroundStyle(Palette.secondary)
                .font(.rounded(w * 0.05, .semibold))
        }
    }

    private func bonus(_ key: String, _ value: String) -> some View {
        VStack {
            Text(key).font(.rounded(w * 0.042)).foregroundStyle(Palette.secondary)
            Text(value).font(.rounded(w * 0.063, .heavy))
        }.frame(maxWidth: .infinity)
    }

    private var actions: some View {
        VStack(spacing: w * 0.04) {
            if record == nil {
                ActionKey(title: "Level \(result.levelCount + 1)", icon: "arrow.right", layout: layout,
                          action: session.nextTimed)
                Button("Main menu", action: session.home).frame(minHeight: 44)
            } else {
                ActionKey(title: "Play again", icon: "arrow.counterclockwise", layout: layout,
                          action: session.startTimed)
                ShareLink(item: "I reached level \(result.levelCount) with \(result.score) points in SOPA!") {
                    Label("Share score", systemImage: "square.and.arrow.up").frame(minHeight: 44)
                }
            }
        }.buttonStyle(.plain)
    }
}

private struct Confetti: View {
    let width: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var burst = false

    var body: some View {
        let colors = [Palette.mint, Palette.orange, Palette.violet, Palette.gold]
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
