import SwiftUI

struct DailyView: View {
    let session: GameSession
    let layout: LayoutSize
    private var w: CGFloat { layout.width }
    private var stats: DailyStats { session.dailyStats }
    private var result: DailyResult? { session.dailyResult }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: "Daily Puzzle", back: session.home) { SoundKey(layout: layout) }
            if layout.wide {
                HStack(spacing: 0) {
                    headline.frame(width: w)
                    VStack(spacing: w * 0.075) { details; actions }.frame(width: w)
                }.frame(maxHeight: .infinity)
            } else {
                Spacer(minLength: 4)
                headline
                Spacer(minLength: 8)
                details
                Spacer(minLength: 8)
                actions
                Spacer(minLength: 4)
            }
        }
    }

    private var headline: some View {
        VStack(spacing: w * 0.033) {
            if let result {
                Stars(count: result.stars, size: w * 0.13, celebrate: true)
                    .padding(.vertical, w * 0.05)
                Text("Daily #\(session.today) solved!").font(.rounded(w * 0.079, .heavy))
                Text("\(result.moves) moves · Target \(result.target)")
                    .font(.rounded(w * 0.048)).foregroundStyle(Palette.secondary)
            } else {
                VStack(spacing: 0) {
                    Text("TODAY").tracking(w * 0.007)
                        .font(.rounded(w * 0.038, .heavy))
                        .frame(maxWidth: .infinity).frame(height: w * 0.1)
                        .background(Palette.mint)
                    Text("#\(session.today)").font(.rounded(w * 0.094, .heavy))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(width: w * 0.36, height: w * 0.176)
                }
                .frame(width: w * 0.4)
                .clipShape(RoundedRectangle(cornerRadius: w * 0.05))
                .background(Block(color: .ivory, radius: w * 0.05, depth: 6))
                .overlay(alignment: .top) {
                    HStack(spacing: w * 0.18) {
                        ForEach(0..<2, id: \.self) { _ in
                            Capsule().fill(Palette.ink).frame(width: w * 0.023, height: w * 0.057)
                        }
                    }.offset(y: -w * 0.029)
                }
                .rotationEffect(.degrees(-5))
                .padding(.vertical, w * 0.04)
                Text("One puzzle for everyone.\nSolve it without hints.")
                    .multilineTextAlignment(.center).font(.rounded(w * 0.05))
            }
        }
        .frame(width: layout.panel)
    }

    private var details: some View {
        VStack(spacing: w * 0.04) {
            HStack(spacing: 0) {
                metric("Streak", stats.streak, icon: "flame.fill", color: Palette.orange)
                metric("Longest", stats.longest, icon: "crown.fill", color: Palette.gold)
                metric("Solved", stats.solved, icon: "checkmark.circle.fill", color: Palette.green)
            }
            Divider()
            HStack(spacing: 0) {
                ForEach((session.today - 6)...session.today, id: \.self) { day in
                    let solved = session.dailyResults[day] != nil
                    let today = session.today == day
                    VStack(spacing: w * 0.015) {
                        Text(["M", "T", "W", "T", "F", "S", "S"][((day + 2) % 7 + 7) % 7])
                            .font(.rounded(w * 0.035)).foregroundStyle(Palette.secondary)
                        ZStack {
                            Circle().fill(solved ? Palette.green : Palette.cream)
                            if solved {
                                Image(systemName: "checkmark").font(.rounded(w * 0.033, .heavy))
                                    .foregroundStyle(Palette.paper)
                            }
                            if today { Circle().stroke(Palette.ink, lineWidth: 2) }
                        }.frame(width: w * 0.071, height: w * 0.071)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(solved ? "Solved" : "Unsolved")
                }
            }
        }
        .padding(w * 0.045)
        .frame(width: layout.panel)
        .background(Block(color: .ivory, radius: w * 0.06, depth: 5))
    }

    private func metric(_ label: String, _ amount: Int, icon: String, color: Color) -> some View {
        VStack(spacing: w * 0.008) {
            Image(systemName: icon).foregroundStyle(color).font(.rounded(w * 0.052))
            Text(String(amount)).font(.rounded(w * 0.072, .heavy))
            Text(label).font(.rounded(w * 0.038)).foregroundStyle(Palette.secondary)
        }.frame(maxWidth: .infinity)
    }

    private var actions: some View {
        VStack(spacing: w * 0.045) {
            if let result {
                ShareLink(item: result.share(day: session.today, streak: stats.streak)) {
                    Label("Share result", systemImage: "square.and.arrow.up")
                        .font(.rounded(w * 0.056, .heavy))
                        .frame(width: layout.panel, height: layout.actionHeight)
                }.buttonStyle(BlockButton(color: .mint, radius: w * 0.06, depth: 6))
            } else {
                ActionKey(title: session.hasDailyDraft ? "Resume puzzle" : "Play today’s puzzle",
                          icon: "play.fill", layout: layout, color: .mint, action: session.playDaily)
            }
            HStack(spacing: 5) {
                Text("Next puzzle in")
                Text(DailyPuzzle.end(of: session.today), style: .timer)
                    .monospacedDigit().fixedSize()
            }.font(.rounded(w * 0.04)).foregroundStyle(Palette.secondary)
        }
    }
}
