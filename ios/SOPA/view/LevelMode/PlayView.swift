import SwiftUI

struct PlayView: View {
    let session: GameSession
    let layout: LayoutSize
    let round: Round
    private var w: CGFloat { layout.width }
    private var tutorial: Bool { round.mode == .tutorial }
    private var timed: Bool { round.mode == .timed }
    private var guide: Bool { tutorial && round.moves == 0 }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: tutorial ? "How to play" : timed ? "Just Play" : "Level mode",
                   back: goBack) {
                if tutorial {
                    RoundButton("Main menu", "xmark", layout.key, action: session.home)
                } else {
                    SoundKey(layout: layout)
                }
            }
            if layout.wide {
                HStack(spacing: 0) {
                    board
                    VStack(spacing: w * 0.1) { details; actions }.frame(width: w)
                }.frame(maxHeight: .infinity)
            } else {
                Spacer(minLength: 0)
                details
                Spacer(minLength: 0)
                board
                Spacer(minLength: 0)
                actions
                Spacer(minLength: 12)
            }
        }
        .allowsHitTesting(tutorial || !round.solved)
    }

    private func goBack() {
        switch round.mode {
        case .level: session.showLevels()
        case .timed: session.home()
        case .tutorial: session.leaveTutorial()
        }
    }

    private var board: some View {
        PuzzleBoard(round: round, size: w, guide: guide, onMove: move)
    }

    private func move(_ shift: Shift) {
        let before = round.moves
        session.move(shift)
        if round.moves > before { Feedback.shared.play(win: round.solved) }
    }

    @ViewBuilder private var details: some View {
        if tutorial {
            VStack(spacing: w * 0.014) {
                Text(round.solved ? "All connected!" : guide ? "Slide the row" : "Connect the gates")
                    .font(.rounded(w * 0.081, .heavy))
                Text(round.solved ? "One path joins both gates\nand uses every pipe." :
                        guide ? "Swipe left. The first tile\ncomes back on the right." :
                        "Slide rows or columns.\nUse every pipe in one path.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Palette.secondary)
                    .font(.rounded(w * 0.046, .semibold))
            }
        } else {
            HStack(spacing: 0) {
                stat(timed ? "Score" : "Level", timed ? session.points : round.number)
                stat("Moves", round.moves)
                stat(timed ? "Target" : "For 3 stars", round.target)
            }.frame(width: layout.panel)
        }
    }

    private func stat(_ label: String, _ amount: Int) -> some View {
        VStack(spacing: 0) {
            Text(label).font(.rounded(w * 0.044)).foregroundStyle(Palette.secondary)
            Text(String(amount))
                .font(.rounded(w * 0.10, .heavy)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.55)
        }.frame(maxWidth: .infinity)
    }

    @ViewBuilder private var actions: some View {
        if tutorial {
            ActionKey(title: round.solved ? "Play level 1" : guide ? "Show move" : "Try again",
                      icon: !guide && !round.solved ? "arrow.counterclockwise" : "arrow.right", layout: layout) {
                if round.solved { session.play(1) }
                else if guide { move(.tutorial) }
                else { round.restart() }
            }
        } else {
            HStack {
                if timed {
                    timer
                } else {
                    smallKey("Levels", "square.grid.2x2", session.showLevels)
                }
                Spacer()
                smallKey("Restart", "arrow.counterclockwise", round.restart)
            }
            .frame(width: layout.panel)
        }
    }

    private func smallKey(_ title: String, _ image: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: image)
                .font(.rounded(w * 0.048))
                .frame(width: w * 0.397, height: max(44, w * 0.156))
        }.buttonStyle(BlockButton(radius: w * 0.058))
    }

    private var timer: some View {
        let urgent = session.seconds <= 5
        let color = Color(rgb: urgent ? 0xb02127 : 0xab391f)
        return VStack(spacing: w * 0.015) {
            Label(String(format: "0:%02d", session.seconds), systemImage: "timer")
                .font(.rounded(w * 0.071, .heavy)).monospacedDigit()
                .foregroundStyle(color)
                .accessibilityLabel("\(session.seconds) seconds left")
            ProgressView(value: Double(session.seconds), total: Double(max(1, round.seconds)))
                .tint(urgent ? color : Palette.orange)
                .scaleEffect(x: 1, y: 1.6)
                .accessibilityHidden(true)
        }.frame(width: w * 0.356)
    }
}
