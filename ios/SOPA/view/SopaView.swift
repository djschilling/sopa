import SwiftUI

struct SopaView: View {
    let session: GameSession

    @AppStorage("sopa.style") private var savedStyle = GameStyle.classic.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let palette = Palette(GameStyle.available(savedStyle, stars: session.rewards.stars))
        GeometryReader { proxy in
            let layout = LayoutSize(proxy.size)
            screen(layout)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(palette.ink)
                .font(.rounded(layout.width * 0.05))
                .tint(palette.tint)
                .environment(\.sopaColors, palette)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.19), value: session.screen.pageName)
                .background(palette.cream.ignoresSafeArea())
        }
        .preferredColorScheme(palette.dark ? .dark : .light)
        .task(id: session.today) {
            let delay = DailyPuzzle.end(of: session.today).timeIntervalSinceNow
            do { try await Task.sleep(for: .seconds(max(0.1, delay))) } catch { return }
            session.refreshDay()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            session.refreshDay()
        }
        .onAppear { session.cloud.synchronize(session) }
        .onReceive(NotificationCenter.default.publisher(for: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
            .receive(on: RunLoop.main)) { session.cloud.changed($0, session: session) }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            session.setActive(false)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            session.setActive(true)
            session.cloud.synchronize(session)
        }
    }

    @ViewBuilder private func screen(_ layout: LayoutSize) -> some View {
        switch session.screen {
        case .statistics: StatisticsView(session: session, layout: layout)
        case .calendar: DailyCalendar(session: session, layout: layout)
        case .practiceDone(let round): PracticeResult(session: session, layout: layout, round: round)
        case .blitzIntro: BlitzIntro(session: session, layout: layout)
        case .menu: StartMenu(session: session, layout: layout)
        case .collection(let settings): CollectionView(session: session, layout: layout, fromSettings: settings)
        case .settings: SettingsView(session: session, layout: layout)
        case .credits: CreditsView(session: session, layout: layout)
        case .levels: LevelGrid(session: session, layout: layout)
        case let .play(round): PlayView(session: session, layout: layout, round: round).id(ObjectIdentifier(round))
        case let .completed(round, result):
            if let progress = session.celebration {
                ChapterCelebration(session: session, layout: layout, progress: progress, round: round, result: result)
            } else {
                LevelComplete(session: session, layout: layout, round: round, result: result)
            }
        case .daily: DailyView(session: session, layout: layout)
        case let .gameOver(result, record): TimedResult(session: session, layout: layout, result: result, record: record)
        }
    }
}

private extension GameSession.Screen {
    // Animate navigation, never the timer or successive Blitz boards.
    var pageName: String {
        switch self {
        case .statistics: "statistics"
        case .calendar: "calendar"
        case .practiceDone: "practiceDone"
        case .blitzIntro: "blitzIntro"
        case .menu: "menu"
        case .collection: "collection"
        case .levels: "levels"
        case .settings: "settings"
        case .credits: "credits"
        case .play: "play"
        case .completed: "completed"
        case .daily: "daily"
        case .gameOver: "gameOver"
        }
    }
}

struct TopBar<Trailing: View>: View {
    let layout: LayoutSize
    let title: String
    var back: () -> Void
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack {
            RoundButton("Back", "arrow.left", layout.key, action: back)
            Spacer()
            trailing()
        }
        .overlay {
            Text(localized(title)).font(.rounded(layout.width * 0.064, .heavy))
                .lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: layout.width * 0.56)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(width: layout.wide ? layout.width * 1.82 : layout.width * 0.86)
        .padding(.top, 6)
        .padding(.bottom, 6)
    }
}

struct SoundKey: View {
    var layout: LayoutSize
    @AppStorage("sound") var sound = true

    var body: some View {
        RoundButton(sound ? "Mute sounds" : "Enable sounds",
                    sound ? "speaker.wave.2" : "speaker.slash", layout.key) {
            sound.toggle()
            if sound { Feedback.shared.play(win: false) }
        }
    }
}
