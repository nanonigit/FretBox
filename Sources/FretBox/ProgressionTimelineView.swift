import FretBoxCore
import SwiftUI

/// Region 3: Visual Chord Progression Timeline showing current chord (Mint), next chord preview (Gold), bar numbers, and click-to-jump.
struct ProgressionTimelineView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    private var nextBarIndex: Int {
        guard !state.bars.isEmpty else { return 0 }
        return (state.currentBarIndex + 1) % state.bars.count
    }

    private var nextBar: ChordBar {
        let all = state.bars
        guard !all.isEmpty else { return state.activeBar }
        return all[nextBarIndex]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.xs) {
            // Top compact controls strip
            HStack(spacing: DS.Spacing.sm) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: DS.Spacing.sm) {
                        HStack(spacing: DS.Spacing.xs) {
                            Text("進行")
                                .font(DS.Typography.caption(textScale, weight: .semibold))
                                .foregroundStyle(theme.secondaryText)

                            Picker("", selection: Binding(
                                get: { state.settings.progression },
                                set: { newProg in
                                    state.settings.progression = newProg
                                    state.currentBarIndex = 0
                                }
                            )) {
                                ForEach(ProgressionType.allCases) { prog in
                                    Text(prog.displayName).tag(prog)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 148)
                        }

                        if !state.settings.progression.isMultiBar {
                            HStack(spacing: 3) {
                                ForEach(ChordQuality.allCases) { quality in
                                    let active = state.settings.oneChordQuality == quality
                                    Button {
                                        state.settings.oneChordQuality = quality
                                    } label: {
                                        Text(quality.symbol)
                                            .font(DS.Typography.mono(textScale, size: 10.5, weight: active ? .bold : .medium))
                                            .padding(.horizontal, 7)
                                            .frame(height: 22)
                                            .background(
                                                RoundedRectangle(cornerRadius: DS.Radius.xs)
                                                    .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                                                            .stroke(active ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline)
                                                    )
                                            )
                                            .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        } else {
                            HStack(spacing: 3) {
                                ForEach([(false, "キー固定"), (true, "コード追従")], id: \.0) { follow, title in
                                    let active = state.settings.followChordScale == follow
                                    Button {
                                        state.settings.followChordScale = follow
                                    } label: {
                                        Text(title)
                                            .font(DS.Typography.caption(textScale, weight: active ? .bold : .medium))
                                            .padding(.horizontal, 7)
                                            .frame(height: 22)
                                            .background(
                                                RoundedRectangle(cornerRadius: DS.Radius.xs)
                                                    .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                                                            .stroke(active ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline)
                                                    )
                                            )
                                            .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            HStack(spacing: 4) {
                                Text(state.dominantBarLabel)
                                    .font(DS.Typography.caption(textScale))
                                    .foregroundStyle(theme.secondaryText)

                                Picker("", selection: $state.settings.v7Override) {
                                    let defaultLabel = "\(state.settings.key.displayName(preferFlat: state.settings.key.prefersFlats)) \(state.settings.selectedScale.shortName)"
                                    ForEach(V7ScaleOverride.allCases) { option in
                                        Text(option.displayName(defaultLabel: defaultLabel)).tag(option)
                                    }
                                }
                                .labelsHidden()
                                .frame(minWidth: 120, maxWidth: 170)
                            }
                        }
                    }
                }

                Spacer(minLength: 4)

                // Chord / Degree / Both display toggle
                if state.settings.progression.isMultiBar {
                    HStack(spacing: 2) {
                        ForEach(ChordBarDisplayStyle.allCases) { style in
                            let selected = state.settings.chordBarDisplayStyle == style
                            Button {
                                state.settings.chordBarDisplayStyle = style
                            } label: {
                                Text(style.shortName)
                                    .font(DS.Typography.caption(textScale, weight: selected ? .bold : .medium))
                                    .padding(.horizontal, 6)
                                    .frame(height: 21)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .stroke(selected ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline)
                                            )
                                    )
                                    .foregroundStyle(selected ? theme.controlSelectedForeground : theme.primaryText)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Always-visible Current -> Next Chord status pill
                HStack(spacing: 5) {
                    Text(barLabel(state.activeBar))
                        .font(DS.Typography.mono(textScale, size: 11.5, weight: .bold))
                        .foregroundStyle(theme.accentMint)
                    if state.bars.count > 1 {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 9 * textScale, weight: .bold))
                            .foregroundStyle(theme.secondaryText)
                        Text("次 \(barLabel(nextBar))")
                            .font(DS.Typography.mono(textScale, size: 11, weight: .bold))
                            .foregroundStyle(theme.targetGold)
                    }
                }
                .padding(.horizontal, DS.Spacing.sm)
                .frame(height: 22)
                .background(
                    Capsule()
                        .fill(theme.elevatedBackground)
                        .overlay(Capsule().stroke(theme.controlBorder, lineWidth: DS.Border.hairline))
                )
            }

            // Visual Timeline Bar Row (shown for multi-bar progressions; 1-chord already shown in the Mint status pill above)
            if state.bars.count > 1 {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: DS.Spacing.xs) {
                            ForEach(Array(state.bars.enumerated()), id: \.offset) { idx, bar in
                                timelineCell(idx: idx, bar: bar)
                                    .id(idx)
                            }
                        }
                    }
                    .onChange(of: state.currentBarIndex) { _, newIdx in
                        withAnimation(.easeInOut(duration: DS.Duration.fast)) {
                            proxy.scrollTo(newIdx, anchor: .center)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, DS.Spacing.sm)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.md)
                .fill(theme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.md)
                        .stroke(theme.cardBorder, lineWidth: DS.Border.hairline)
                )
        )
    }

    private func timelineCell(idx: Int, bar: ChordBar) -> some View {
        let isCurrent = idx == state.currentBarIndex
        let isNext = state.bars.count > 1 && idx == nextBarIndex
        let minCellWidth: CGFloat = state.bars.count <= 4 ? 140 : 86

        return Button {
            state.selectBar(idx)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(String(format: "%02d", idx + 1))
                        .font(DS.Typography.mono(textScale, size: 9.5, weight: .semibold))
                        .foregroundStyle(
                            isCurrent ? theme.controlSelectedForeground.opacity(0.78)
                            : (isNext ? theme.targetGold : theme.secondaryText)
                        )
                    Spacer(minLength: 2)
                    if isCurrent {
                        Text(state.isPlaying ? "演奏中" : "現在")
                            .font(.system(size: 9 * textScale, weight: .bold))
                            .foregroundStyle(theme.controlSelectedForeground.opacity(0.85))
                    } else if isNext {
                        Text("次")
                            .font(.system(size: 9 * textScale, weight: .bold))
                            .foregroundStyle(theme.targetGold)
                    }
                }

                Text(barLabel(bar))
                    .font(.system(size: 14 * textScale, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        isCurrent ? theme.controlSelectedForeground
                        : (isNext ? theme.targetGold : theme.primaryText)
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, DS.Spacing.sm)
            .padding(.vertical, 5)
            .frame(minWidth: minCellWidth, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.sm)
                    .fill(isCurrent ? theme.controlSelectedBackground : theme.elevatedBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: DS.Radius.sm)
                            .stroke(
                                isCurrent ? theme.accentMint
                                : (isNext ? theme.targetGold : theme.controlBorder),
                                lineWidth: (isCurrent || isNext) ? DS.Border.regular : DS.Border.hairline
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func barLabel(_ bar: ChordBar) -> String {
        let name = bar.symbol(preferFlat: state.settings.key.prefersFlats)
        let degree = bar.romanDegreeSymbol(relativeTo: state.settings.key)
        switch state.settings.chordBarDisplayStyle {
        case .chordName: return name
        case .degree: return degree
        case .both: return "\(name) (\(degree))"
        }
    }
}
