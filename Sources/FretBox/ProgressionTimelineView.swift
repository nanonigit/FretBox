import FretBoxCore
import SwiftUI

/// Region 3 (Wave A09 + Wave C foundation):
/// Large, 1-meter-legible Current Chord (28–36pt) + Next Chord (20–26pt) + Bar/Beat indicator + Interactive Timeline Strip.
struct ProgressionTimelineView: View {
    @Bindable var state: AppState
    var emphasizeChords: Bool = false
    @Environment(\.colorScheme) private var colorScheme
    @State private var showLoopPopover: Bool = false
    @State private var customLoopStart: Int = 1
    @State private var customLoopEnd: Int = 4

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    private var nextBarIndex: Int {
        guard !state.bars.isEmpty else { return 0 }
        if let range = state.loopBarRange {
            let lo = max(0, min(range.lowerBound, state.bars.count - 1))
            let hi = max(lo, min(range.upperBound, state.bars.count - 1))
            return (state.currentBarIndex >= hi || state.currentBarIndex < lo) ? lo : (state.currentBarIndex + 1)
        }
        return (state.currentBarIndex + 1) % state.bars.count
    }

    private var nextBar: ChordBar {
        let all = state.bars
        guard !all.isEmpty else { return state.activeBar }
        return all[nextBarIndex]
    }

    var body: some View {
        HStack(alignment: .center, spacing: DS.Spacing.md) {
            // Left Priority-1 Hero Display: Large Current Chord + Next Chord + Bar & Beat
            heroChordDisplay

            Divider()
                .frame(height: emphasizeChords ? 52 : 44)
                .overlay(theme.cardBorder)

            // Right Interactive Controls & Bar Timeline
            VStack(alignment: .leading, spacing: 5) {
                progressionControlsRow

                if state.bars.count > 1 {
                    ScrollViewReader { proxy in
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 5) {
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
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.md)
                .fill(theme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.md)
                        .stroke(theme.cardBorder, lineWidth: DS.Border.hairline)
                )
        )
    }

    // MARK: - Priority 1 Large Chord Hero (A09: 28–36pt Current / 20–26pt Next)

    private var heroChordDisplay: some View {
        let currentSize: CGFloat = emphasizeChords ? 34 : 30
        let nextSize: CGFloat = emphasizeChords ? 24 : 21

        return HStack(alignment: .center, spacing: DS.Spacing.md) {
            // Current Chord
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(String(format: "BAR %02d/%02d", state.currentBarIndex + 1, max(state.bars.count, 1)))
                        .font(.system(size: 9.5 * textScale, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.accentMint)

                    // Mini live beat dots right beside bar number
                    HStack(spacing: 3) {
                        ForEach(0..<4, id: \.self) { beat in
                            let lit = state.isPlaying && state.currentBeatIndex == beat
                            Circle()
                                .fill(lit ? (beat == 0 ? theme.targetGold : theme.accentMint) : theme.controlBorder)
                                .frame(width: 5, height: 5)
                        }
                    }
                }

                Text(barLabel(state.activeBar))
                    .font(.system(size: currentSize * min(textScale, 1.15), weight: .heavy, design: .rounded))
                    .foregroundStyle(theme.accentMint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(minWidth: 96, alignment: .leading)

            // Next Chord Preview (always shown for multi-bar)
            if state.bars.count > 1 {
                Image(systemName: "arrow.right")
                    .font(.system(size: 13 * textScale, weight: .bold))
                    .foregroundStyle(theme.secondaryText)

                VStack(alignment: .leading, spacing: 1) {
                    Text("NEXT")
                        .font(.system(size: 9 * textScale, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.targetGold.opacity(0.9))

                    Text(barLabel(nextBar))
                        .font(.system(size: nextSize * min(textScale, 1.15), weight: .bold, design: .rounded))
                        .foregroundStyle(theme.targetGold)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(minWidth: 68, alignment: .leading)
            }
        }
    }

    // MARK: - Controls Row

    private var progressionControlsRow: some View {
        HStack(spacing: DS.Spacing.sm) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DS.Spacing.sm) {
                    HStack(spacing: 4) {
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
                        .frame(width: 142)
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
                                        .frame(height: 21)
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

                        Picker("", selection: $state.settings.v7Override) {
                            let defaultLabel = "V7: \(state.settings.key.displayName(preferFlat: state.settings.key.prefersFlats)) \(state.settings.selectedScale.shortName)"
                            ForEach(V7ScaleOverride.allCases) { option in
                                Text(option.displayName(defaultLabel: defaultLabel)).tag(option)
                            }
                        }
                        .labelsHidden()
                        .frame(minWidth: 118, maxWidth: 160)
                    }
                }
            }

            if state.settings.progression.isMultiBar {
                // FIX-08: Arbitrary Start/End Bar-Range Loop Popover (supports any range e.g. 3-7, 4-6, 8-11, 12-only)
                Button {
                    if let r = state.loopBarRange {
                        customLoopStart = r.lowerBound + 1
                        customLoopEnd = r.upperBound + 1
                    } else {
                        customLoopStart = state.currentBarIndex + 1
                        customLoopEnd = min(state.currentBarIndex + 4, state.bars.count)
                    }
                    showLoopPopover.toggle()
                } label: {
                    let loopText: String = {
                        if let r = state.loopBarRange {
                            return "↻ \(r.lowerBound + 1)–\(r.upperBound + 1)小節"
                        }
                        return "↻ 区間ループ"
                    }()
                    Text(loopText)
                        .font(.system(size: 9.5 * textScale, weight: state.loopBarRange != nil ? .bold : .medium))
                        .padding(.horizontal, 7)
                        .frame(height: 20)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(state.loopBarRange != nil ? theme.targetGold.opacity(0.22) : theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(state.loopBarRange != nil ? theme.targetGold : theme.controlBorder, lineWidth: DS.Border.hairline))
                        )
                        .foregroundStyle(state.loopBarRange != nil ? theme.targetGold : theme.primaryText)
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showLoopPopover, arrowEdge: .bottom) {
                    arbitraryLoopPopover
                }
                .help("開始小節・終了小節を自由に指定して区間ループ（フレーズ試聴ループとは独立）")

                HStack(spacing: 2) {
                    ForEach(ChordBarDisplayStyle.allCases) { style in
                        let selected = state.settings.chordBarDisplayStyle == style
                        Button {
                            state.settings.chordBarDisplayStyle = style
                        } label: {
                            Text(style.shortName)
                                .font(.system(size: 9.5 * textScale, weight: selected ? .bold : .medium))
                                .padding(.horizontal, 6)
                                .frame(height: 20)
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
        }
    }

    // MARK: - Compact Timeline Cell

    private func timelineCell(idx: Int, bar: ChordBar) -> some View {
        let isCurrent = idx == state.currentBarIndex
        let isNext = state.bars.count > 1 && idx == nextBarIndex
        let isInLoop = state.loopBarRange?.contains(idx) ?? false
        let isOutOfLoop = state.loopBarRange != nil && !isInLoop
        let minCellWidth: CGFloat = state.bars.count <= 4 ? 104 : 68

        return Button {
            state.selectBar(idx)
        } label: {
            HStack(spacing: 4) {
                Text(String(format: "%02d", idx + 1))
                    .font(.system(size: 9 * textScale, weight: .semibold, design: .monospaced))
                    .foregroundStyle(
                        isCurrent ? theme.controlSelectedForeground.opacity(0.75)
                        : (isNext ? theme.targetGold : theme.secondaryText)
                    )
                Text(barLabel(bar))
                    .font(.system(size: 11.5 * textScale, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        isCurrent ? theme.controlSelectedForeground
                        : (isNext ? theme.targetGold : theme.primaryText)
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 7)
            .frame(minWidth: minCellWidth, minHeight: 22)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(isCurrent ? theme.controlSelectedBackground : theme.elevatedBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(
                                isCurrent ? theme.accentMint
                                : (isNext ? theme.targetGold : (isInLoop ? theme.accentMint.opacity(0.55) : theme.controlBorder)),
                                lineWidth: (isCurrent || isNext) ? DS.Border.regular : DS.Border.hairline
                            )
                    )
            )
            .opacity(isOutOfLoop ? 0.42 : 1.0)
        }
        .buttonStyle(.plain)
    }

    private var arbitraryLoopPopover: some View {
        let total = max(state.bars.count, 1)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("任意小節区間ループ")
                    .font(.system(size: 12.5, weight: .bold))
                Spacer()
                if state.loopBarRange != nil {
                    Button("解除") {
                        state.setLoopBarRange(nil)
                        showLoopPopover = false
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("開始小節").font(.system(size: 10)).foregroundStyle(.secondary)
                    Picker("", selection: Binding(
                        get: { min(max(customLoopStart, 1), total) },
                        set: { newStart in
                            customLoopStart = newStart
                            if customLoopEnd < newStart { customLoopEnd = newStart }
                        }
                    )) {
                        ForEach(1...total, id: \.self) { n in
                            Text("\(n)小節目").tag(n)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 96)
                }

                Text("〜").font(.system(size: 12, weight: .bold)).padding(.top, 12)

                VStack(alignment: .leading, spacing: 2) {
                    Text("終了小節").font(.system(size: 10)).foregroundStyle(.secondary)
                    Picker("", selection: Binding(
                        get: { min(max(customLoopEnd, customLoopStart), total) },
                        set: { newEnd in
                            customLoopEnd = max(newEnd, customLoopStart)
                        }
                    )) {
                        ForEach(min(max(customLoopStart, 1), total)...total, id: \.self) { n in
                            Text("\(n)小節目").tag(n)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 96)
                }
            }

            Button {
                let lo = max(0, min(customLoopStart - 1, total - 1))
                let hi = max(lo, min(customLoopEnd - 1, total - 1))
                state.setLoopBarRange(lo...hi)
                showLoopPopover = false
            } label: {
                Text("\(customLoopStart)〜\(customLoopEnd)小節をループ適用")
                    .font(.system(size: 11.5, weight: .bold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)

            Divider()

            Text("クイック選択")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 5) {
                Button("現在1小節") {
                    state.setLoopBarRange(state.currentBarIndex...state.currentBarIndex)
                    showLoopPopover = false
                }
                if total >= 2 {
                    Button("2小節") {
                        let end = min(state.currentBarIndex + 1, total - 1)
                        state.setLoopBarRange(state.currentBarIndex...end)
                        showLoopPopover = false
                    }
                }
                if total >= 4 {
                    Button("4小節") {
                        let end = min(state.currentBarIndex + 3, total - 1)
                        state.setLoopBarRange(state.currentBarIndex...end)
                        showLoopPopover = false
                    }
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)

            if total >= 12 {
                HStack(spacing: 5) {
                    Button("1–4") { state.setLoopBarRange(0...3); showLoopPopover = false }
                    Button("3–7") { state.setLoopBarRange(2...6); showLoopPopover = false }
                    Button("5–8") { state.setLoopBarRange(4...7); showLoopPopover = false }
                    Button("9–12") { state.setLoopBarRange(8...11); showLoopPopover = false }
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
        }
        .padding(12)
        .frame(width: 264)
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
