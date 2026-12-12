import SwiftUI

struct StarMeter: View {
    let rewards: Rewards
    let width: CGFloat
    @Environment(\.sopaColors) private var palette

    var body: some View {
        VStack(spacing: width * 0.014) {
            HStack(spacing: width * 0.019) {
                Image(systemName: "star.fill").foregroundStyle(palette.gold)
                    .shadow(color: .black.opacity(0.18), radius: 0, y: 1)
                Text("\(rewards.stars) / 300").font(.rounded(width * 0.047, .heavy)).monospacedDigit()
                Image(systemName: "chevron.right").font(.rounded(width * 0.033))
            }
            ProgressView(value: Double(rewards.stars), total: 300)
                .tint(palette.gold)
                .frame(width: width * 0.31)
        }
        .frame(width: width * 0.43, height: max(44, width * 0.13))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(localized("Progress, %d of 300 stars", rewards.stars))
    }
}

struct CollectionView: View {
    let session: GameSession
    let layout: LayoutSize
    let fromSettings: Bool
    @Environment(\.sopaColors) private var palette
    @AppStorage("sopa.style") private var savedStyle = GameStyle.classic.rawValue
    @State private var medals = false
    @State private var preview = Round(LevelTranslator().fromString(levelLines:
        ["1", "1", "6", "#", "nnnnn", "sacon", "noien", "nuogf", "nnnnn"]), mode: .tutorial)

    private var w: CGFloat { layout.width }
    private var rewards: Rewards { session.rewards }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(layout: layout, title: "Progress", back: fromSettings ? session.showSettings : session.home) {
                if fromSettings { RoundButton("Main menu", "house", layout.key, action: session.home) }
            }
            ScrollView {
                VStack(spacing: w * 0.044) {
                    summary
                    HStack(spacing: w * 0.025) {
                        tab("Designs", selected: !medals) { medals = false }
                        tab("Achievements", selected: medals) { medals = true }
                    }
                    if medals {
                        ForEach(rewards.achievements) { award in achievement(award) }
                    } else {
                        let columns = Array(repeating: GridItem(.flexible(), spacing: w * 0.036), count: layout.wide ? 3 : 2)
                        LazyVGrid(columns: columns, spacing: w * 0.04) {
                            ForEach(GameStyle.allCases) { style in card(style) }
                        }
                    }
                }
                .padding(.vertical, w * 0.045)
                .frame(width: layout.wide ? w * 1.5 : layout.panel)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var summary: some View {
        VStack(spacing: w * 0.017) {
            HStack {
                Image(systemName: "star.fill").foregroundStyle(palette.gold)
                Text("\(rewards.stars) / 300")
                Spacer()
                Image(systemName: "trophy.fill").foregroundStyle(palette.pipe)
                Text("\(rewards.earned) / \(rewards.achievements.count)")
            }
            .font(.rounded(w * 0.055, .heavy))
            ProgressView(value: Double(rewards.stars), total: 300).tint(palette.gold)
            if let next = rewards.nextStyle {
                let left = next.threshold - rewards.stars
                Text(localized(left == 1 ? "%d more star for %@" : "%d more stars for %@", left, localized(next.title)))
                    .font(.rounded(w * 0.041)).foregroundStyle(palette.secondary)
                    .lineLimit(1).minimumScaleFactor(0.78)
            } else {
                Text("All designs unlocked").font(.rounded(w * 0.041)).foregroundStyle(palette.secondary)
            }
        }
    }

    private func tab(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(localized(title)).font(.rounded(w * 0.044, .heavy))
                .lineLimit(1).minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: max(44, w * 0.115))
        }
        .buttonStyle(BlockButton(color: selected ? .lilac : .ivory, radius: w * 0.045, depth: 4))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func card(_ style: GameStyle) -> some View {
        let open = rewards.stars >= style.threshold
        let active = palette.style == style
        let sample = Palette(style)
        let shape = RoundedRectangle(cornerRadius: w * 0.05, style: .continuous)
        return Button {
            guard open else { return }
            savedStyle = style.rawValue
        } label: {
            VStack(spacing: w * 0.012) {
                ZStack(alignment: .topTrailing) {
                    PuzzleBoard(round: preview, size: w * 0.245)
                        .environment(\.sopaColors, sample)
                        .allowsHitTesting(false)
                        .frame(maxWidth: .infinity)
                    if active {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.rounded(w * 0.055))
                            .foregroundStyle(sample.tint)
                    } else if !open {
                        Image(systemName: "lock.fill").font(.rounded(w * 0.039))
                            .foregroundStyle(sample.secondary)
                    }
                }
                Text(localized(style.title)).font(.rounded(w * 0.043, .heavy))
                    .lineLimit(1).minimumScaleFactor(0.73)
                HStack(spacing: w * 0.01) {
                    if open {
                        Text(localized(active ? "Selected" : "Choose"))
                    } else {
                        Image(systemName: "star.fill").foregroundStyle(sample.gold)
                        Text(String(style.threshold))
                    }
                }.font(.rounded(w * 0.035)).foregroundStyle(sample.secondary)
            }
            .padding(.horizontal, w * 0.021)
            .padding(.vertical, w * 0.022)
            .foregroundStyle(sample.ink)
            .background(shape.fill(sample.paper))
            .overlay(shape.strokeBorder(active ? palette.tint : palette.sand.opacity(0.55), lineWidth: active ? 3 : 1))
            .background(shape.fill(palette.sand).offset(y: w * 0.01))
            .contentShape(shape)
        }
        .buttonStyle(SamplePress())
        .disabled(!open)
        .accessibilityLabel(localized(style.title))
        .accessibilityValue(open ? localized(active ? "Selected" : "Choose") : localized("Locked until %d stars", style.threshold))
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private func achievement(_ award: Milestone) -> some View {
        HStack(spacing: w * 0.035) {
            Image(systemName: award.icon)
                .font(.rounded(w * 0.06))
                .foregroundStyle(award.earned ? Color(rgb: 0x704418) : palette.secondary)
                .frame(width: w * 0.13, height: w * 0.13)
                .background(award.earned ? palette.gold : palette.cream, in: Circle())
            VStack(alignment: .leading, spacing: w * 0.019) {
                Text(localized(award.title)).font(.rounded(w * 0.043, .heavy)).fixedSize(horizontal: false, vertical: true)
                HStack {
                    ProgressView(value: Double(min(award.amount, award.goal)), total: Double(award.goal))
                        .tint(award.earned ? palette.tint : palette.pipe)
                    Text("\(min(award.amount, award.goal)) / \(award.goal)")
                        .font(.rounded(w * 0.036)).foregroundStyle(palette.secondary)
                }
            }
            if award.earned {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(palette.tint)
                    .accessibilityLabel("Unlocked")
            }
        }
        .padding(w * 0.038)
        .background(Block(color: .ivory, radius: w * 0.05, depth: 4))
        .accessibilityElement(children: .combine)
    }
}

private struct SamplePress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct UnlockNotice: View {
    let messages: [String]
    let width: CGFloat

    var body: some View {
        if !messages.isEmpty {
            VStack(spacing: 3) {
                ForEach(messages, id: \.self) { message in
                    Label(message, systemImage: "trophy.fill")
                        .font(.rounded(width * 0.039, .heavy)).lineLimit(1).minimumScaleFactor(0.72)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Block(color: .lilac, radius: width * 0.04, depth: 3))
            .frame(maxWidth: width * 0.84)
        }
    }
}
