import SwiftUI

struct StartMenu: View {
    @Environment(\.sopaColors) private var palette
    let session: GameSession
    let layout: LayoutSize
    private var w: CGFloat { layout.width }

    private var playLabel: String {
        if session.resumeNumber != nil { return "Resume" }
        if session.solvedCount == 0 { return "Start" }
        return session.solvedCount == session.infos.count ? "Replay" : "Continue"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                SoundKey(layout: layout)
                Spacer()
                Button { session.showCollection() } label: {
                    StarMeter(rewards: session.rewards, width: w)
                }
                .buttonStyle(BlockButton(radius: w * 0.065, depth: 4))
                Spacer()
                RoundButton("Settings", "gearshape", layout.key, action: session.showSettings)
            }
            .frame(width: w * (layout.wide ? 1.82 : 0.86))
            .padding(.top, 6)
            if layout.wide {
                HStack(spacing: 0) { logo; controls }
                    .frame(maxHeight: .infinity)
            } else {
                Spacer(minLength: 0)
                logo
                Spacer(minLength: 0)
                controls
                Spacer(minLength: 10)
            }
        }
    }

    private var logo: some View {
        LetterBlocks(width: w)
    }

    private var controls: some View {
        VStack(spacing: w * 0.039) {
            Button {
                session.play(session.resumeNumber ?? session.latest)
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(localized(playLabel))
                            .font(.rounded(w * 0.044))
                        Text(localized("Level %d", session.resumeNumber ?? session.latest)).font(.rounded(w * 0.069, .heavy))
                    }
                    Spacer()
                    Image(systemName: "play.fill").font(.rounded(w * 0.059))
                }
                .padding(.horizontal, w * 0.06)
                .frame(width: layout.panel, height: w * 0.216)
            }
            .buttonStyle(BlockButton(color: .orange, radius: w * 0.06, depth: 6))
            mode("Daily Puzzle", icon: session.dailyResult == nil ? "calendar" : "checkmark.circle.fill",
                 detail: session.dailyStats.streak > 0 ? "🔥 \(session.dailyStats.streak)" : "#\(session.today)", color: .mint,
                 action: session.showDaily)
            mode("SOPA Blitz", icon: "bolt.fill", detail: localized("Best %d", session.bestScore), color: .lilac,
                 action: session.prepareBlitz)
            HStack(spacing: w * 0.04) {
                Button(action: session.openLevels) {
                    HStack {
                        Image(systemName: "square.grid.2x2")
                        Text("Levels")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(.rounded(w * 0.053, .heavy))
                    .padding(.horizontal, w * 0.055)
                    .frame(width: w * 0.64, height: w * 0.16)
                }.buttonStyle(BlockButton(radius: w * 0.05))
                Button { session.tutorial() } label: {
                    Image(systemName: "questionmark")
                        .font(.rounded(w * 0.064, .heavy))
                        .frame(width: w * 0.16, height: w * 0.16)
                }
                .buttonStyle(BlockButton(radius: w * 0.05))
                .accessibilityLabel("How to play")
            }
        }
        .frame(width: w)
    }

    private func mode(_ title: String, icon: String, detail: String, color: BlockColor,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: w * 0.028) {
                Image(systemName: icon).frame(width: w * 0.06)
                Text(localized(title))
                Spacer(minLength: 0)
                Text(detail).font(.rounded(w * 0.04)).padding(.horizontal, w * 0.023)
                    .padding(.vertical, w * 0.01).background(palette.paper.opacity(0.55), in: Capsule())
            }
            .font(.rounded(w * 0.053, .heavy))
            .lineLimit(1).minimumScaleFactor(0.68)
            .padding(.horizontal, w * 0.05)
            .frame(width: layout.panel, height: w * 0.173)
        }
        .buttonStyle(BlockButton(color: color, radius: w * 0.055))
    }
}

struct SettingsView: View {
    let session: GameSession
    let layout: LayoutSize
    @AppStorage("sound") var sound = true
    @AppStorage("haptics") var haptics = true

    var body: some View {
        let w = layout.width
        VStack {
            TopBar(layout: layout, title: "Settings", back: session.home) { EmptyView() }
            ScrollView {
                VStack(spacing: w * 0.055) {
                    VStack(spacing: 0) {
                        Toggle(isOn: $sound) { Label("Sounds", systemImage: "speaker.wave.2") }
                            .frame(minHeight: layout.actionHeight)
                        Divider()
                        Toggle(isOn: $haptics) { Label("Haptics", systemImage: "iphone.radiowaves.left.and.right") }
                            .frame(minHeight: layout.actionHeight)
                    }
                    .padding(.horizontal, w * 0.055)
                    .frame(width: layout.panel)
                    .background(Block(color: .ivory, radius: w * 0.06, depth: 5))
                    ActionKey(title: "Designs & achievements", icon: "chevron.right", layout: layout,
                              color: .mint, leading: "trophy.fill") { session.showCollection(fromSettings: true) }
                    ActionKey(title: "Statistics", icon: "chevron.right", layout: layout,
                              color: .orange, leading: "chart.bar.fill", action: session.statistics)
                    CloudSettings(session: session, width: w)
                    ActionKey(title: "Credits", icon: "chevron.right", layout: layout,
                              color: .lilac, leading: "person.2", action: session.showCredits)
                    ShareLink(item: localized("Play SOPA! https://sopaapp.com")) {
                        HStack {
                            Label("Share SOPA", systemImage: "square.and.arrow.up")
                            Spacer()
                        }.padding(.horizontal, w * 0.06)
                            .frame(width: layout.panel, height: layout.actionHeight)
                    }.buttonStyle(BlockButton(radius: w * 0.06))
                    Link("Follow @sopagame", destination: URL(string: "https://twitter.com/sopagame")!)
                        .frame(minHeight: 44)
                }
                .padding(.top, w * (layout.wide ? 0.04 : 0.08))
                .frame(maxWidth: .infinity)
            }
        }
    }
}

struct CreditsView: View {
    @Environment(\.sopaColors) private var palette
    let session: GameSession
    let layout: LayoutSize

    var body: some View {
        VStack {
            TopBar(layout: layout, title: "Credits", back: session.showSettings) {
                RoundButton("Main menu", "house", layout.key, action: session.home)
            }
            ScrollView {
                VStack(spacing: layout.width * 0.075) {
                    LetterBlocks(width: layout.width * 0.78)
                    credit("Development", "David Schilling · @schillda710\nRaphael Schilling · @ubuntius")
                    credit("Design", "Raphael Schilling · @ubuntius")
                    credit("Menu music", "axtoncrolley · opengameart.org")
                    Link("sopaapp.com", destination: URL(string: localized("https://sopaapp.com/"))!)
                        .frame(minHeight: 44)
                }.frame(maxWidth: .infinity)
            }
        }
    }

    private func credit(_ role: String, _ people: String) -> some View {
        VStack(spacing: 6) {
            Text(localized(role)).font(.rounded(layout.width * 0.057, .heavy))
            Text(people).font(.rounded(layout.width * 0.044, .semibold))
                .foregroundStyle(palette.secondary).multilineTextAlignment(.center)
        }
    }
}
