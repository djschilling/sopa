import SwiftUI
import UniformTypeIdentifiers

struct CloudSettings: View {
    let session: GameSession
    let width: CGFloat
    @Environment(\.sopaColors) private var palette
    var body: some View {
        let cloud = session.cloud
        VStack(alignment: .leading, spacing: 9) {
            Toggle(isOn: Binding(get: { cloud.enabled }, set: { cloud.toggle($0, session: session) })) {
                Label("iCloud sync", systemImage: "icloud")
            }
            Text("Merge level records, daily results and Blitz high scores. Designs and achievements follow your progress. Reports stay local.")
                .fixedSize(horizontal: false, vertical: true)
            if cloud.enabled || cloud.message != "Off" {
                Text(localized(cloud.message)).foregroundStyle(palette.tint)
            }
        }
        .font(.rounded(width * 0.041))
        .padding(width * 0.05)
        .frame(width: width * 0.84)
        .background(Block(color: .ivory, radius: width * 0.06, depth: 4))
    }
}

private struct PlayReport: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    let bytes: Data
    init(_ csv: String) { bytes = Data(csv.utf8) }
    init(configuration: ReadConfiguration) throws { bytes = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}

struct StatisticsView: View {
    let session: GameSession
    let layout: LayoutSize
    @State private var exporting = false
    @State private var failed = false
    @Environment(\.sopaColors) private var palette
    private var w: CGFloat { layout.width }
    var body: some View {
        let all = session.insights.summary
        let levels = session.insights.campaign
        let seconds = Int(all.seconds)
        VStack(spacing: 0) {
            TopBar(layout: layout, title: "Statistics", back: session.showSettings) {
                RoundButton("Main menu", "house", layout.key, action: session.home)
            }
            ScrollView {
                VStack(spacing: w * 0.045) {
                    HStack {
                        badge("Perfect levels", "star.fill", session.infos.filter { $0.stars == 3 }.count, .orange)
                        badge("Longest streak", "flame.fill", session.dailyStats.longest, .mint)
                        badge("Best Blitz", "bolt.fill", session.bestScore, .lilac)
                    }
                    VStack(spacing: w * 0.036) {
                        Text("Stars by chapter").font(.rounded(w * 0.05, .heavy))
                        ForEach(Campaign.chapters.indices, id: \.self) { i in
                            let progress = ChapterProgress(index: i, infos: session.infos)
                            let max = 3 * progress.chapter.ids.count
                            HStack {
                                Image(systemName: progress.chapter.symbol).frame(width: w * 0.07)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(localized(progress.chapter.title)).font(.rounded(w * 0.035))
                                    ProgressView(value: Double(progress.stars), total: Double(max)).tint(palette.tint)
                                }
                                Text("\(progress.stars)/\(max)").monospacedDigit()
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }.padding(w * 0.05).background(Block(color: .ivory, radius: w * 0.05, depth: 4))
                    Text("On this device").font(.rounded(w * 0.052, .heavy))
                    VStack(spacing: w * 0.036) {
                        line("Puzzles solved", String(all.solved))
                        line("Moves", String(all.moves))
                        line("Play time", String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60))
                        line("Hints used", String(all.hints))
                        line("Level solves without hints", levels.solved == 0 ? "—" : "\(Int((100 * Double(levels.unassisted) / Double(levels.solved)).rounded())) %")
                    }.padding(w * 0.05).background(Block(color: .ivory, radius: w * 0.05, depth: 4))
                    Text("Counts include replays since tracking started. Export a local CSV with attempts, time, moves, hints, restarts, undos, exits and stars per level.")
                        .font(.rounded(w * 0.039, .semibold)).foregroundStyle(palette.secondary)
                    ActionKey(title: "Export test report", icon: "square.and.arrow.up", layout: layout,
                              color: .mint) { exporting = true }
                }.font(.rounded(w * 0.042)).frame(width: layout.panel)
                    .padding(.vertical, w * 0.05).frame(maxWidth: .infinity)
            }
        }
        .fileExporter(isPresented: $exporting, document: PlayReport(session.insights.csv(infos: session.infos)),
                      contentType: .commaSeparatedText, defaultFilename: localized("SOPA-Leveltest")) { result in
            if case .failure = result { failed = true }
        }
        .alert("Export failed", isPresented: $failed) { Button("OK") {} }
    }

    private func badge(_ title: String, _ symbol: String, _ value: Int, _ color: BlockColor) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol)
            Text(String(value)).font(.rounded(w * 0.06, .heavy)).lineLimit(1).minimumScaleFactor(0.65)
            Text(localized(title)).font(.rounded(w * 0.036)).lineLimit(2, reservesSpace: true)
                .minimumScaleFactor(0.75).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(.vertical, w * 0.032)
            .background(Block(color: color, radius: w * 0.045, depth: 4))
    }

    private func line(_ title: String, _ value: String) -> some View {
        HStack {
            Text(localized(title))
            Spacer()
            Text(value).fontWeight(.heavy)
        }
    }
}
