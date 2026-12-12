import SwiftUI

struct LevelGrid: View {
    let session: GameSession
    let layout: LayoutSize
    private var w: CGFloat { layout.width }
    private var pageCount: Int { max(1, (session.infos.count + GameSession.pageSize - 1) / GameSession.pageSize) }

    var body: some View {
        @Bindable var session = session
        let first = session.page * GameSession.pageSize + 1
        VStack(spacing: 0) {
            TopBar(layout: layout, title: "Levels", back: session.home) {
                RoundButton("How to play", "questionmark", layout.key) { session.tutorial(fromLevels: true) }
            }
            Spacer(minLength: 4)
            HStack {
                Text("\(first) – \(min(first + GameSession.pageSize - 1, session.infos.count))")
                Spacer()
                Text("\(session.solvedCount) / \(session.infos.count) solved")
                    .foregroundStyle(Palette.secondary)
            }
            .font(.rounded(w * 0.044))
            .frame(width: layout.wide ? w * 1.62 : layout.panel)
            TabView(selection: $session.page) {
                ForEach(0..<pageCount, id: \.self) { page in
                    grid(page).tag(page)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(width: layout.wide ? w * 1.78 : w, height: w * (layout.wide ? 0.63 : 1.22))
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

    private func grid(_ page: Int) -> some View {
        let infos = session.infos.dropFirst(page * GameSession.pageSize).prefix(GameSession.pageSize)
        let side = w * (layout.wide ? 0.232 : 0.252)
        let columns = Array(repeating: GridItem(.fixed(side), spacing: w * 0.04), count: layout.wide ? 6 : 3)
        return LazyVGrid(columns: columns, spacing: w * 0.043) {
            ForEach(infos, id: \.levelId) { info in
                let current = info.levelId == session.latest && info.fewestMoves < 0
                Button {
                    session.play(info.levelId)
                } label: {
                    VStack(spacing: w * 0.009) {
                        Text("\(info.levelId)").font(.rounded(w * 0.081, .heavy))
                        if info.locked {
                            Image(systemName: "lock").font(.rounded(w * 0.046))
                        } else if current {
                            Image(systemName: "play.fill").font(.rounded(w * 0.046))
                        } else {
                            Stars(count: info.stars, size: w * 0.04)
                        }
                    }
                    .frame(width: side, height: side)
                    .foregroundStyle(info.locked ? Palette.secondary : Palette.ink)
                    .background {
                        if info.locked {
                            RoundedRectangle(cornerRadius: w * 0.06).stroke(Palette.sand, lineWidth: 1.4)
                        } else {
                            Block(color: current ? .orange : .ivory, radius: w * 0.06, depth: w * 0.014)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(info.locked)
                .accessibilityLabel("Level \(info.levelId)")
                .accessibilityValue(info.locked ? "Locked" : current ? "Play" : "\(info.stars) stars")
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, w * 0.04)
    }
}
