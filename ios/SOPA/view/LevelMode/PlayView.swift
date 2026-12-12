import SwiftUI

extension Shift {
    var instruction: String {
        if horizontal { return localized(step < 0 ? "Slide row %d left" : "Slide row %d right", index + 1) }
        return localized(step < 0 ? "Slide column %d up" : "Slide column %d down", index + 1)
    }
}

struct PlayView: View {
    @Environment(\.sopaColors) private var palette
    @State private var showHint = false
    @State private var confirmHint = false
    let session: GameSession
    let layout: LayoutSize
    let round: Round
    private var w: CGFloat { layout.width }
    private var tutorial: Bool { round.mode == .tutorial }
    private var timed: Bool { round.mode == .timed }
    private var daily: Bool { round.mode == .daily || round.mode == .practice }
    private var lesson: Bool { round.mode == .level && round.number <= 3 && !round.replay && !round.solved }
    private var title: String {
        switch round.mode {
        case .level: "Level mode"
        case .daily: "Daily Puzzle"
        case .practice: "Practice"
        case .tutorial: "How to play"
        case .timed: "SOPA Blitz"
        }
    }
    private var guide: Bool { tutorial && round.moves == 0 }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: title,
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
        .alert("Use a hint?", isPresented: $confirmHint) {
            Button("Cancel", role: .cancel) {}
            Button("Show hint", action: revealHint)
        } message: {
            Text("You can earn up to 2 stars with one hint and 1 star with two or more. Restart the level to try for 3 stars again.")
        }
        .onChange(of: session.seconds) { _, remaining in
            if timed && (1...5).contains(remaining) { Feedback.shared.countdown(remaining) }
        }
    }

    private func goBack() {
        switch round.mode {
        case .level: session.showLevels()
        case .timed: session.home()
        case .daily: session.showDaily()
        case .practice: session.showCalendar()
        case .tutorial: session.leaveTutorial()
        }
    }

    private func toggleHint() {
        if showHint { showHint = false }
        else if round.hintedPositions.isEmpty { confirmHint = true }
        else { revealHint() }
    }

    private func revealHint() {
        round.useHint()
        showHint = true
    }

    private var hint: Shift? {
        if guide { return .tutorial }
        return showHint || (lesson && round.moves == 0) ? PuzzleHints.next(round.level) : nil
    }

    private var prompt: String? {
        if showHint { return hint?.instruction ?? "Undo a move to get back on track" }
        if lesson {
            if round.moves > 0 { return "Use every pipe to join the gates" }
            switch round.number {
            case 1: return "Swipe the row left to connect"
            case 2: return "Swipe this column up"
            default: return "Slide down. The pipe wraps to the top."
            }
        }
        if timed && round.number == 1 && round.moves == 0 { return "Hit the target to build a combo" }
        if round.flow.incomplete { return localized("Almost! Use all %d pipes.", round.flow.total) }
        return nil
    }

    private var board: some View {
        PuzzleBoard(round: round, size: w, guide: hint, onMove: move)
            .overlay(alignment: .bottom) {
                if let prompt {
                    Text(localized(prompt))
                        .lineLimit(1).minimumScaleFactor(0.74)
                        .font(.rounded(w * 0.041))
                        .foregroundStyle(palette.ink)
                        .padding(.horizontal, 12).padding(.vertical, 4)
                        .background(palette.gold.opacity(0.42), in: Capsule())
                        .frame(maxWidth: w * 0.93)
                        .offset(y: w * 0.018)
                        .allowsHitTesting(false)
                }
            }
            .onChange(of: round.revision) { _, _ in showHint = false }
    }

    private func move(_ shift: Shift) {
        let before = round.moves
        session.move(shift)
        if round.moves > before { Feedback.shared.play(win: round.solved) }
    }

    @ViewBuilder private var details: some View {
        if tutorial {
            VStack(spacing: w * 0.014) {
                Text(localized(round.solved ? "All connected!" : guide ? "Slide the row" : "Connect the gates"))
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .font(.rounded(w * 0.081, .heavy))
                Text(localized(round.solved ? "One path joins both gates\nand uses every pipe." :
                        guide ? "Swipe left. The first tile\ncomes back on the right." :
                        "Slide rows or columns.\nUse every pipe in one path."))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(palette.secondary)
                    .font(.rounded(w * 0.046, .semibold))
            }
        } else {
            VStack(spacing: w * 0.026) {
                if round.mode == .level {
                    Stars(count: round.availableStars, size: w * 0.061, inactive: palette.secondary.opacity(0.36))
                        .accessibilityLabel(localized("Up to %d of 3 stars", round.availableStars))
                }
                HStack(spacing: 0) {
                    stat(timed ? "Score" : daily ? "Daily" : "Level", timed ? session.points : round.number)
                        .overlay { if timed { reward(points: true) } }
                    stat("Moves", round.moves)
                    stat(timed || round.availableStars < 3 ? "Target" : "For 3 stars", round.target)
                }
            }.frame(width: layout.panel)
        }
    }

    private func stat(_ label: String, _ amount: Int) -> some View {
        VStack(spacing: 0) {
            Text(localized(label)).font(.rounded(w * 0.044)).foregroundStyle(palette.secondary)
            Text(String(amount))
                .font(.rounded(w * 0.10, .heavy)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.55)
        }.frame(maxWidth: .infinity)
    }

    @ViewBuilder private var actions: some View {
        if tutorial {
            ActionKey(title: round.solved ? localized("Play level %d", session.latest) : guide ? "Show move" : "Try again",
                      icon: !guide && !round.solved ? "arrow.counterclockwise" : "arrow.right", layout: layout) {
                if round.solved { session.play(session.latest) }
                else if guide { move(.tutorial) }
                else { round.restart() }
            }
        } else if timed {
            HStack {
                timer.overlay { reward(points: false) }
                Spacer()
                VStack(spacing: w * 0.007) {
                    Text("×\(session.multiplier)").font(.rounded(w * 0.067, .heavy))
                        .foregroundStyle(session.multiplier > 1 ? palette.violet : palette.ink)
                        .contentTransition(.numericText())
                    Text("Combo").font(.rounded(w * 0.032))
                }
                .accessibilityLabel(localized("Multiplier %d", session.multiplier))
                Spacer()
                Button(action: session.restartTimed) {
                    VStack(spacing: w * 0.008) {
                        Image(systemName: "arrow.counterclockwise").font(.rounded(w * 0.052))
                        Text("Restart").font(.rounded(w * 0.041))
                    }.frame(width: w * 0.26, height: max(48, w * 0.16))
                }.buttonStyle(BlockButton(radius: w * 0.058))
            }.frame(width: layout.panel)
        } else {
            HStack(spacing: w * 0.03) {
                tool("Undo", "arrow.uturn.backward", active: showHint && hint == nil) {
                    if round.undo() { Feedback.shared.play(win: false) }
                }
                .disabled(!round.canUndo)
                .opacity(round.canUndo ? 1 : 0.55)
                if !daily { tool("Hint", "lightbulb.fill", active: showHint, action: toggleHint) }
                tool("Restart", "arrow.counterclockwise", action: round.restart)
            }
        }
    }

    private func tool(_ title: String, _ icon: String, active: Bool = false,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: w * 0.008) {
                Image(systemName: icon).font(.rounded(w * 0.052))
                Text(localized(title)).font(.rounded(w * 0.041))
                    .lineLimit(1).minimumScaleFactor(0.78)
            }
            .frame(width: w * (daily ? 0.405 : 0.26), height: max(48, w * 0.16))
        }
        .buttonStyle(BlockButton(color: active ? .lilac : .ivory, radius: w * 0.047))
    }

    @ViewBuilder private func reward(points: Bool) -> some View {
        if let result = session.award {
            let gain = points ? result.score - result.lastScore : result.extraTime
            if gain > 0 {
                BlitzAward(text: points ? "+\(gain)" : localized("+%d s", gain),
                           width: w, points: points)
            }
        }
    }

    private var timer: some View {
        let urgent = session.seconds <= 5
        let color = palette.dark ? Color(rgb: urgent ? 0xff9187 : 0xffcd86) : Color(rgb: urgent ? 0xb02127 : 0xab391f)
        return VStack(spacing: w * 0.015) {
            Label(String(format: "0:%02d", session.seconds), systemImage: "timer")
                .font(.rounded(w * 0.071, .heavy)).monospacedDigit()
                .foregroundStyle(color)
                .accessibilityLabel(localized("%d seconds left", session.seconds))
            ProgressView(value: Double(session.seconds), total: Double(JustPlayServiceImpl.timeLimit))
                .tint(urgent ? color : palette.orange)
                .scaleEffect(x: 1, y: 1.6)
                .accessibilityHidden(true)
        }.frame(width: w * 0.356)
    }
}


private struct BlitzAward: View {
    @Environment(\.sopaColors) private var palette
    let text: String
    let width: CGFloat
    let points: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = false

    var body: some View {
        let direction: CGFloat = points ? 1 : -1
        Text(text)
            .font(.rounded(width * 0.055, .heavy))
            .padding(.horizontal, width * 0.038).padding(.vertical, width * 0.012)
            .foregroundStyle(Color(rgb: 0x332139))
            .background(points ? palette.gold : palette.highlight, in: Capsule())
            .offset(y: direction * width * (reduceMotion ? 0.12 : landed ? 0 : 0.30))
            .opacity(landed ? 0 : 1)
            .onAppear {
                withAnimation(.easeIn(duration: 0.50).delay(0.20)) { landed = true }
            }
            .allowsHitTesting(false)
    }
}
