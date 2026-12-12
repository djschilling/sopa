import SwiftUI

struct LevelGrid: View {
    @Environment(\.sopaColors) private var palette
    let session: GameSession
    let layout: LayoutSize
    private var w: CGFloat { layout.width }
    private var pageCount: Int { Campaign.pages.count }
    private var page: Campaign.Page { Campaign.pages[session.page] }
    private var chapter: Campaign.Chapter { Campaign.chapters[page.chapter] }
    private var accent: Color {
        [palette.gold, palette.highlight, Color(rgb: 0xd7c6ff), palette.pipe, Color(rgb: 0x9bd9ff), Color(rgb: 0xffb4c7)][page.chapter]
    }

    var body: some View {
        @Bindable var session = session
        VStack(spacing: 0) {
            TopBar(layout: layout, title: "Levels", back: session.home) {
                RoundButton("How to play", "questionmark", layout.key) { session.tutorial(fromLevels: true) }
            }
            Spacer(minLength: 4)
            HStack(spacing: w * 0.03) {
                Image(systemName: chapter.symbol)
                    .font(.rounded(w * 0.055))
                    .frame(width: w * 0.106, height: w * 0.106)
                    .foregroundStyle(Color(rgb: 0x332139))
                    .background(accent, in: RoundedRectangle(cornerRadius: w * 0.035))
                VStack(alignment: .leading, spacing: 2) {
                    Text(localized("Chapter %d", page.chapter + 1)).font(.rounded(w * 0.035))
                        .foregroundStyle(palette.secondary)
                    Text(localized(chapter.title)).font(.rounded(w * 0.052, .heavy))
                }
                Spacer(minLength: 2)
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(session.solvedCount) / \(session.infos.count)").font(.rounded(w * 0.044))
                    Text("solved").font(.rounded(w * 0.035)).foregroundStyle(palette.secondary)
                }
            }
            .frame(width: layout.wide ? w * 1.62 : layout.panel)
            TabView(selection: $session.page) {
                ForEach(Campaign.pages.indices, id: \.self) { i in
                    grid(Campaign.pages[i]).tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(width: layout.wide ? w * 1.78 : w, height: w * (layout.wide ? 0.63 : 1.16))
            Spacer(minLength: 4)
            HStack {
                RoundButton("Previous page", "chevron.left", layout.key) {
                    withAnimation { session.page = max(0, session.page - 1) }
                }
                .disabled(session.page == 0).opacity(session.page == 0 ? 0.35 : 1)
                Spacer()
                Text("\(session.page + 1) / \(pageCount)").font(.rounded(w * 0.048))
                Spacer()
                RoundButton("Next page", "chevron.right", layout.key) {
                    withAnimation { session.page = min(pageCount - 1, session.page + 1) }
                }
                .disabled(session.page == pageCount - 1).opacity(session.page == pageCount - 1 ? 0.35 : 1)
            }
            .frame(width: layout.panel)
            .padding(.bottom, w * 0.06)
        }
    }

    private func grid(_ page: Campaign.Page) -> some View {
        let side = w * (layout.wide ? 0.248 : 0.245)
        let count = page.indices.count
        let rows = layout.wide ? [count / 2, count - count / 2] :
            (count == 10 ? [2, 3, 3, 2] : Array(repeating: 3, count: count / 3))
        return VStack(spacing: w * 0.04) {
            ForEach(rows.indices, id: \.self) { row in
                let start = page.indices.lowerBound + rows.prefix(row).reduce(0, +)
                HStack(spacing: w * 0.043) {
                    ForEach(start..<(start + rows[row]), id: \.self) { index in
                        if session.infos.indices.contains(index) {
                            tile(session.infos[index], number: index + 1, side: side)
                        }
                    }
                }
            }
        }
        .padding(.bottom, w * 0.01)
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
        .accessibilityLabel("Level \(number)")
        .accessibilityValue(info.locked ? localized("Locked") : current ? localized("Play") :
                                info.stars == 1 ? localized("1 star") : localized("%d stars", info.stars))
    }
}
