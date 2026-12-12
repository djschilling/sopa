import SwiftUI

struct SopaView: View {
    let session: GameSession
    @Environment(\.scenePhase) private var phase

    var body: some View {
        GeometryReader { proxy in
            let layout = LayoutSize(proxy.size)
            screen(layout)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(Palette.ink)
                .font(.rounded(layout.width * 0.05))
                .tint(Palette.green)
                .background(Palette.cream.ignoresSafeArea())
        }
        .preferredColorScheme(.light)
        .task(id: session.today) {
            let delay = DailyPuzzle.end(of: session.today).timeIntervalSinceNow
            do { try await Task.sleep(for: .seconds(max(0.1, delay))) } catch { return }
            session.refreshDay()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            session.refreshDay()
        }
        .onChange(of: phase) { _, value in session.setActive(value == .active) }
    }

    @ViewBuilder private func screen(_ layout: LayoutSize) -> some View {
        switch session.screen {
        case .menu: StartMenu(session: session, layout: layout)
        case .settings: SettingsView(session: session, layout: layout)
        case .credits: CreditsView(session: session, layout: layout)
        case .levels: LevelGrid(session: session, layout: layout)
        case let .play(round): PlayView(session: session, layout: layout, round: round).id(ObjectIdentifier(round))
        case let .completed(round, result): LevelComplete(session: session, layout: layout, round: round, result: result)
        case .daily: DailyView(session: session, layout: layout)
        case let .gameOver(result, record): TimedResult(session: session, layout: layout, result: result, record: record)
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
            Text(title).font(.rounded(layout.width * 0.064, .heavy))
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
