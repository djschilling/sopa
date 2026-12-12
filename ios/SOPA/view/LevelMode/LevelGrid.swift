import SwiftUI

struct LevelGrid: View {
    @Environment(\.sopaColors) private var palette
    let session: GameSession
    let layout: LayoutSize
    private var w: CGFloat { layout.width }
    private var span: CGFloat { layout.wide ? w * 1.65 : layout.panel }
    private var title: String {
        switch session.scope {
        case .overview: "Levels"
        case .chapter(let index): Campaign.chapters[index].title
        case .missing: "Missing stars"
        case .drafts: "In progress"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: title, back: session.scope == .overview ? session.home : session.openLevels) {
                if session.scope == .overview {
                    RoundButton("How to play", "questionmark", layout.key) { session.tutorial(fromLevels: true) }
                } else {
                    RoundButton("Main menu", "house", layout.key, action: session.home)
                }
            }
            ScrollView {
                VStack(spacing: w * 0.044) {
                    switch session.scope {
                    case .overview: overview
                    case .chapter(let index):
                        let ids = Campaign.chapters[index].ids
                        let progress = ChapterProgress(index: index, infos: session.infos)
                        HStack {
                            Text(localized("Chapter %d", index + 1))
                            Spacer()
                            Label("\(progress.stars) / \(3 * ids.count)", systemImage: "star.fill")
                        }.font(.rounded(w * 0.045))
                        grid(session.infos.indices.filter { ids.contains(session.infos[$0].levelId) }.map { $0 + 1 })
                        HStack {
                            RoundButton("Previous chapter", "chevron.left", layout.key) { session.scope = .chapter(index - 1) }
                                .disabled(index == 0).opacity(index == 0 ? 0.35 : 1)
                            Spacer()
                            Text("\(index + 1) / \(Campaign.chapters.count)")
                            Spacer()
                            let last = index == Campaign.chapters.count - 1
                            RoundButton("Next chapter", "chevron.right", layout.key) { session.scope = .chapter(index + 1) }
                                .disabled(last).opacity(last ? 0.35 : 1)
                        }
                    case .missing:
                        if session.missing.isEmpty { Text("No missing stars on solved levels.") }
                        else {
                            ActionKey(title: "Collect stars", icon: "star.fill", layout: layout, action: session.collectStars)
                            grid(session.missing)
                        }
                    case .drafts:
                        if session.drafts.isEmpty { Text("No puzzles in progress.") }
                        else { grid(session.drafts) }
                    }
                }
                .multilineTextAlignment(.center)
                .padding(.vertical, w * 0.05)
                .frame(width: span)
                .frame(maxWidth: .infinity)
            }
            .id(session.scope)
        }
    }

    private var overview: some View {
        VStack(spacing: w * 0.038) {
            HStack(spacing: w * 0.03) {
                filter("Missing stars", "star.leadinghalf.filled", .missing, .lilac)
                filter("In progress", "bookmark.fill", .drafts, .mint)
            }
            HStack {
                Text("All levels")
                Spacer()
                Text("\(session.solvedCount) / \(session.infos.count)")
            }.font(.rounded(w * 0.048, .heavy)).padding(.top, w * 0.018)
            ForEach(Campaign.chapters.indices, id: \.self) { i in
                chapterRow(ChapterProgress(index: i, infos: session.infos))
            }
        }
    }

    private func filter(_ text: String, _ symbol: String, _ scope: LevelScope, _ color: BlockColor) -> some View {
        Button { session.scope = scope } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                Text(localized(text)).font(.rounded(w * 0.041, .heavy)).lineLimit(1).minimumScaleFactor(0.78)
            }.frame(maxWidth: .infinity, minHeight: w * 0.17)
        }.buttonStyle(BlockButton(color: color, radius: w * 0.045))
    }

    private func chapterRow(_ progress: ChapterProgress) -> some View {
        let chapter = progress.chapter
        let current = Campaign.ids.indices.contains(session.latest - 1)
            && chapter.ids.contains(Campaign.ids[session.latest - 1]) && !progress.finished
        let locked = !session.infos.contains { chapter.ids.contains($0.levelId) && !$0.locked }
        return Button { session.scope = .chapter(progress.index) } label: {
            HStack(spacing: w * 0.032) {
                Image(systemName: progress.perfect ? "medal.fill" : chapter.symbol)
                    .font(.rounded(w * 0.057))
                    .foregroundStyle(progress.perfect ? Color(rgb: 0x684316) : palette.ink)
                    .frame(width: w * 0.115, height: w * 0.115)
                    .background(progress.perfect ? palette.gold : palette.cream.opacity(0.65), in: Circle())
                VStack(alignment: .leading, spacing: 5) {
                    Text(localized(chapter.title)).font(.rounded(w * 0.049, .heavy))
                    HStack(spacing: w * 0.045) {
                        Label("\(progress.solved)/\(chapter.ids.count)", systemImage: "checkmark.circle")
                        Label("\(progress.stars)/\(3 * chapter.ids.count)", systemImage: "star.fill")
                    }.font(.rounded(w * 0.038))
                }
                Spacer(minLength: 0)
                Image(systemName: locked ? "lock.fill" : "chevron.right")
            }
            .padding(.horizontal, w * 0.04).frame(height: w * 0.19)
        }
        .buttonStyle(BlockButton(color: current ? .orange : .ivory, radius: w * 0.05))
        .disabled(locked).opacity(locked ? 0.65 : 1)
    }

    private func grid(_ numbers: [Int]) -> some View {
        let side = w * 0.245
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(side), spacing: w * 0.043),
                                         count: layout.wide ? 5 : 3), spacing: w * 0.045) {
            ForEach(numbers, id: \.self) { number in
                tile(session.infos[number - 1], number: number, side: side)
            }
        }
    }

    private func tile(_ info: LevelInfo, number: Int, side: CGFloat) -> some View {
        let current = number == session.latest && info.fewestMoves < 0
        return Button {
            session.play(number)
        } label: {
            VStack(spacing: w * 0.009) {
                Text("\(number)").font(.rounded(w * 0.081, .heavy))
                if info.locked {
                    Image(systemName: "lock").font(.rounded(w * 0.046))
                } else if current {
                    Image(systemName: "play.fill").font(.rounded(w * 0.046))
                } else {
                    Stars(count: info.stars, size: w * 0.04)
                }
            }
            .frame(width: side, height: side)
            .foregroundStyle(info.locked ? palette.secondary : palette.ink)
            .background {
                if info.locked {
                    RoundedRectangle(cornerRadius: w * 0.06).stroke(palette.sand, lineWidth: 1.4)
                } else {
                    Block(color: current ? .orange : .ivory, radius: w * 0.06, depth: w * 0.014)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(info.locked)
        .accessibilityLabel(localized("Level %d", number))
        .accessibilityValue(info.locked ? localized("Locked") : current ? localized("Play") :
                                info.stars == 1 ? localized("1 star") : localized("%d stars", info.stars))
    }
}
