import SwiftUI
import UserNotifications

struct PuzzleMonth {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
    let days: Range<Int>
    let leading: Int
    let start: Date

    init(day: Int) {
        let calendar = Self.calendar
        let date = DailyPuzzle.end(of: max(1, day) - 1)
        let interval = calendar.dateInterval(of: .month, for: date)!
        start = interval.start
        days = DailyPuzzle.number(at: start)..<DailyPuzzle.number(at: interval.end)
        leading = (calendar.component(.weekday, from: start) + 5) % 7
    }

    func complete(_ results: [Int: DailyResult]) -> Bool {
        days.allSatisfy { results[$0] != nil }
    }
}

struct DailyCalendar: View {
    let session: GameSession
    let layout: LayoutSize
    @Environment(\.sopaColors) private var palette
    private var w: CGFloat { layout.width }
    private var month: PuzzleMonth { PuzzleMonth(day: session.calendarDay) }
    private var title: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
        formatter.calendar = PuzzleMonth.calendar
        formatter.timeZone = PuzzleMonth.calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        return formatter.string(from: month.start)
    }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: "Calendar", back: session.showDaily) {
                RoundButton("Main menu", "house", layout.key, action: session.home)
            }
            ScrollView {
                VStack(spacing: w * 0.045) {
                    HStack {
                        let first = month.days.lowerBound == 1
                        RoundButton("Previous month", "chevron.left", layout.key) {
                            session.calendarDay = month.days.lowerBound - 1
                        }.disabled(first).opacity(first ? 0.3 : 1)
                        Spacer()
                        Text(title).font(.rounded(w * 0.055, .heavy))
                        Spacer()
                        let last = month.days.upperBound > session.today
                        RoundButton("Next month", "chevron.right", layout.key) {
                            session.calendarDay = month.days.upperBound
                        }.disabled(last).opacity(last ? 0.3 : 1)
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 9) {
                        let names = Array(localized("MTWTFSS"))
                        ForEach(names.indices, id: \.self) { i in Text(String(names[i])).font(.rounded(w * 0.035)) }
                        ForEach(0..<month.leading, id: \.self) { _ in Color.clear.frame(height: 1) }
                        ForEach(month.days, id: \.self) { day in dayButton(day) }
                    }
                    let solved = month.days.filter { session.dailyResults[$0] != nil }.count
                    if month.complete(session.dailyResults) {
                        Label("Month medal earned!", systemImage: "medal.fill")
                            .padding(12).background(Block(color: .lilac, radius: 16, depth: 4))
                    } else {
                        Label(localized("%d of %d days toward the month medal", solved, month.days.count),
                              systemImage: "medal")
                    }
                    Text("Tap an earlier day to practice. Your streak and daily scores stay unchanged.")
                        .foregroundStyle(palette.secondary)
                    ReminderSettings(width: w)
                }
                .font(.rounded(w * 0.043)).multilineTextAlignment(.center)
                .frame(width: w * 0.89).padding(.vertical, w * 0.05).frame(maxWidth: .infinity)
            }
        }
    }

    private func dayButton(_ day: Int) -> some View {
        let current = day == session.today
        let rating = session.dailyResults[day]?.stars
        let number = day - month.days.lowerBound + 1
        return Button {
            if current { session.showDaily() } else { session.practice(day) }
        } label: {
            VStack(spacing: 3) {
                Text(String(number)).font(.rounded(w * 0.044, .heavy))
                if let rating {
                    Stars(count: rating, size: w * 0.026)
                } else {
                    Image(systemName: current ? "play.fill" : "circle").font(.rounded(w * 0.023))
                }
            }.frame(maxWidth: .infinity, minHeight: max(44, w * 0.13))
        }.buttonStyle(BlockButton(color: current ? .mint : .ivory, radius: w * 0.033, depth: 3))
            .disabled(day > session.today).opacity(day > session.today ? 0.3 : 1)
    }
}

private struct ReminderSettings: View {
    let width: CGFloat
    @State private var enabled = false
    @State private var time = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var issue: String?
    @State private var applying = false
    private let identifier = "sopa.daily.reminder"
    private let center = UNUserNotificationCenter.current()

    var body: some View {
        VStack(spacing: 8) {
            Toggle("Daily reminder", isOn: Binding(get: { enabled }, set: update))
            if enabled {
                DatePicker("Time", selection: Binding(get: { time }, set: { time = $0; update(true) }),
                           displayedComponents: .hourAndMinute)
            }
            if let issue {
                Text(localized(issue)).font(.rounded(width * 0.039))
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    Link("Open settings", destination: url)
                }
            }
        }
        .disabled(applying)
        .padding(width * 0.042).background(Block(color: .ivory, radius: width * 0.05, depth: 4))
        .task {
            let requests = await center.pendingNotificationRequests()
            if let trigger = requests.first(where: { $0.identifier == identifier })?.trigger as? UNCalendarNotificationTrigger {
                time = trigger.nextTriggerDate() ?? time
                enabled = true
                if await center.notificationSettings().authorizationStatus == .denied { issue = "Notifications are disabled." }
            }
        }
    }

    private func update(_ value: Bool) {
        issue = nil
        guard value else {
            enabled = false
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            return
        }
        applying = true
        Task { @MainActor in
            defer { applying = false }
            do {
                guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                    issue = "Notifications are disabled."
                    return
                }
                let content = UNMutableNotificationContent()
                content.title = "SOPA"
                content.body = NSString.localizedUserNotificationString(
                    forKey: "Ready for today’s puzzle?", arguments: nil
                )
                content.sound = .default
                let components = Calendar.current.dateComponents([.hour, .minute], from: time)
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
                enabled = true
            } catch { issue = "Could not set reminder." }
        }
    }
}

struct PracticeResult: View {
    let session: GameSession
    let layout: LayoutSize
    let round: Round
    var body: some View {
        let score = DailyResult(moves: round.moves, target: round.target)
        VStack {
            TopBar(layout: layout, title: "Practice", back: session.showCalendar) {
                RoundButton("Main menu", "house", layout.key, action: session.home)
            }
            Spacer()
            Stars(count: score.stars, size: layout.width * 0.1, celebrate: true)
            Text(localized("SOPA Daily #%d", round.number))
            Text(localized("%d moves · Target %d", round.moves, round.target))
            PuzzleBoard(round: round, size: layout.width * 0.58)
            ActionKey(title: "Calendar", icon: "calendar", layout: layout, action: session.showCalendar)
            Spacer()
        }
    }
}

struct DailyShare: View {
    let session: GameSession
    let result: DailyResult
    let layout: LayoutSize
    @Environment(\.sopaColors) private var palette

    @MainActor private var card: Image {
        let content = VStack(spacing: 24) {
            Text("SOPA").font(.rounded(62, .heavy)).foregroundStyle(palette.tint)
            Text(localized("Daily #%d solved!", session.today)).font(.rounded(29, .heavy))
            Stars(count: result.stars, size: 74, celebrate: true).padding(.vertical, 22)
            Text(localized("%d moves · Target %d", result.moves, result.target)).font(.rounded(25))
            Label("\(session.dailyStats.streak)", systemImage: "flame.fill")
                .font(.rounded(30, .heavy)).frame(width: 128, height: 62)
                .background(Block(color: .mint, radius: 22, depth: 4))
            Text("sopaapp.com").font(.rounded(19)).foregroundStyle(palette.secondary)
        }
        .frame(width: 450, height: 520).foregroundStyle(palette.ink)
        .background(palette.cream).environment(\.sopaColors, palette)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        return Image(uiImage: renderer.uiImage ?? UIImage())
    }

    var body: some View {
        let image = card
        ShareLink(item: image, message: Text(result.share(day: session.today, streak: session.dailyStats.streak)),
                  preview: SharePreview("SOPA", image: image)) {
            Label("Share result", systemImage: "square.and.arrow.up")
                .font(.rounded(layout.width * 0.056, .heavy))
                .frame(width: layout.panel, height: layout.actionHeight)
        }.buttonStyle(BlockButton(color: .mint, radius: layout.width * 0.06))
    }
}
