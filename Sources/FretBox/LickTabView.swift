import FretBoxCore
import SwiftUI

struct LickTabView: View {
    @Bindable var state: AppState
    let item: ScaleTipItem
    let theme: AppTheme
    let textScale: CGFloat

    @State private var containerWidth: CGFloat = 900
    @State private var showTechniqueLegend: Bool = false

    var body: some View {
        let resolved = item.resolvedSteps(
            root: state.activeContext.root,
            instrument: state.settings.instrument,
            constrainedBoxes: state.activeConstraintBoxes
        ) ?? item.resolvedSteps(
            root: state.activeContext.root,
            instrument: state.settings.instrument
        )
        let stringNames = state.settings.instrument == .guitar
            ? ["e", "B", "G", "D", "A", "E"]
            : ["G", "D", "A", "E"]

        let lastNoteStartBar = resolved.last.map { Int(floor(($0.beatPosition + 0.001) / 4.0)) + 1 } ?? 1
        let phraseChordBars = item.resolvedChordBars(for: state.activeContext.root)
        let totalBars = max(1, max(lastNoteStartBar, phraseChordBars?.count ?? 0))

        // Compute balanced collision-free minimum width per bar based on ACTUAL step density
        // (avoids stretching sparse 6–8 note bars with a single 16th pair into huge 2-bar rows)
        let minBarWidths: [CGFloat] = (0..<totalBars).map { b in
            let barSteps = resolved.filter { Int(floor(($0.beatPosition + 0.001) / 4.0)) == b }
            let hasBend = barSteps.contains { $0.notes.contains { $0.bendKind != nil } }
            let s = min(textScale, 1.2)
            let effectiveSlots = max(barSteps.count, 6)
            let slotPx: CGFloat = (hasBend ? 25.0 : 22.0) * s
            return CGFloat(effectiveSlots) * slotPx + 42.0
        }
        let maxBarMinWidth = minBarWidths.max() ?? 190.0

        let clefColumnWidth: CGFloat = 14.0
        let stringLabelWidth: CGFloat = 18.0
        let leftHeaderWidth: CGFloat = clefColumnWidth + stringLabelWidth + 6.0
        let usableWidth = max(containerWidth - leftHeaderWidth - 28.0, 260.0)

        // Fit 4 bars/row cleanly whenever bars fit comfortably; wrap to 2 bars/row only for truly dense 16th bars or narrow windows
        let barsPerRow: Int = {
            if totalBars <= 2 { return totalBars }
            if maxBarMinWidth * 4.0 > usableWidth + 48.0 { return 2 }
            if totalBars >= 5 { return usableWidth >= 820 ? 4 : 2 }
            return usableWidth >= 820 ? totalBars : 2
        }()
        let rowCount = Int(ceil(Double(totalBars) / Double(barsPerRow)))

        VStack(alignment: .leading, spacing: 7) {
            // Header Row 1: Single-line Title + Right-aligned Action Controls
            HStack(spacing: 6) {
                Text("TAB: \(item.lickTitle)")
                    .font(.system(size: 12.5 * min(textScale, 1.22), weight: .bold))
                    .foregroundStyle(theme.primaryText)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .help(item.lickTitle)

                Spacer(minLength: 8)

                // Color highlight toggle
                Button {
                    state.tabColorHighlight.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Circle()
                            .fill(Color(red: 0.90, green: 0.26, blue: 0.26))
                            .frame(width: 6, height: 6)
                        Text("色分け")
                            .font(.system(size: 10.5 * min(textScale, 1.15), weight: .semibold))
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(state.tabColorHighlight
                                  ? Color(red: 0.90, green: 0.26, blue: 0.26).opacity(theme.isDark ? 0.22 : 0.12)
                                  : theme.controlBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(state.tabColorHighlight
                                            ? Color(red: 0.90, green: 0.26, blue: 0.26).opacity(0.65)
                                            : theme.controlBorder, lineWidth: 1)
                            )
                    )
                    .foregroundStyle(state.tabColorHighlight
                                     ? (theme.isDark ? Color(red: 1.0, green: 0.68, blue: 0.68) : Color(red: 0.78, green: 0.16, blue: 0.16))
                                     : theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("ルート(赤)・コードトーン(黄)・重ねスケール音(シアン)を色分け表示")

                // Degree sub-label toggle
                Button {
                    state.tabShowDegrees.toggle()
                } label: {
                    Text("度数")
                        .font(.system(size: 10.5 * min(textScale, 1.15), weight: .semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.5)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(state.tabShowDegrees
                                      ? theme.accentBlue.opacity(theme.isDark ? 0.32 : 0.16)
                                      : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(state.tabShowDegrees ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                                )
                        )
                        .foregroundStyle(state.tabShowDegrees ? theme.accentBlue : theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("各フレットの下に度数（R / ♭3 / 5 / 9 等）を併記")

                Button {
                    state.loopLickPreview.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "repeat")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("ループ")
                            .font(.system(size: 10.5 * min(textScale, 1.15), weight: .semibold))
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(state.loopLickPreview
                                  ? theme.accentBlue.opacity(theme.isDark ? 0.32 : 0.16)
                                  : theme.controlBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(state.loopLickPreview ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                            )
                    )
                    .foregroundStyle(state.loopLickPreview ? theme.accentBlue : theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("フレーズ試聴をループ再生（ショートカット: L）")

                // Auto +5 BPM toggle
                Button {
                    state.autoTempoUpEnabled.toggle()
                } label: {
                    let isOn = state.loopLickPreview && state.autoTempoUpEnabled
                    let liveLabel: String = {
                        if state.isPreviewingLick, isOn, let liveBPM = state.activeLickBPM {
                            return "自動+5 (\(liveBPM))"
                        }
                        return "自動+5BPM"
                    }()
                    Text(liveLabel)
                        .font(.system(size: 10 * min(textScale, 1.15), weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 3.5)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(isOn
                                      ? Color.orange.opacity(theme.isDark ? 0.25 : 0.15)
                                      : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(isOn ? Color.orange.opacity(0.8) : theme.controlBorder, lineWidth: 1)
                                )
                        )
                        .foregroundStyle(isOn ? Color.orange : theme.secondaryText)
                }
                .buttonStyle(.plain)
                .disabled(!state.loopLickPreview)
                .opacity(state.loopLickPreview ? 1.0 : 0.45)
                .help("ループON時、2周ごとに自動で +5 BPM（上限 200 BPM）")

                // 4-beat count-in toggle
                Button {
                    state.countInEnabled.toggle()
                } label: {
                    Text("カウント")
                        .font(.system(size: 10 * min(textScale, 1.15), weight: .semibold))
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 3.5)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(state.countInEnabled
                                      ? theme.accentBlue.opacity(theme.isDark ? 0.28 : 0.15)
                                      : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(state.countInEnabled ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                                )
                        )
                        .foregroundStyle(state.countInEnabled ? theme.accentBlue : theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("試聴開始前に1小節（4拍）のカウントインクリックを鳴らす")

                Button {
                    if state.isPreviewingLick {
                        state.stopLickPreview()
                    } else {
                        state.previewLick(item: item)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: state.isPreviewingLick ? "stop.fill" : "play.fill")
                            .font(.system(size: 10))
                        Text(state.isPreviewingLick ? "停止" : "試聴")
                            .font(.system(size: 11 * min(textScale, 1.2), weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(state.isPreviewingLick
                                  ? Color(red: 0.86, green: 0.24, blue: 0.22)
                                  : theme.accentBlue)
                    )
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .help("現在のキーとテンポ（\(state.settings.bpm) BPM）でフレーズを試聴（ショートカット: P / Shift+Space）")
            }

            // Header Row 2: Meta Badges + Compact Color Legend + Technique Guide (?) Popover
            HStack(spacing: 7) {
                Text("\(totalBars)小節")
                    .font(.system(size: 10 * min(textScale, 1.15), weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule()
                            .fill(theme.accentBlue.opacity(theme.isDark ? 0.22 : 0.12))
                    )
                    .foregroundStyle(theme.isDark ? Color(red: 0.72, green: 0.87, blue: 1.0) : theme.accentBlue)

                if let boxBadge = state.activeBoxConstraintBadgeText {
                    Text(boxBadge)
                        .font(.system(size: 10 * min(textScale, 1.15), weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(
                            Capsule()
                                .fill(Color(red: 0.12, green: 0.62, blue: 0.94).opacity(theme.isDark ? 0.26 : 0.14))
                        )
                        .foregroundStyle(theme.isDark ? Color(red: 0.50, green: 0.88, blue: 1.0) : Color(red: 0.05, green: 0.48, blue: 0.78))
                }

                if phraseChordBars != nil {
                    Button {
                        state.followPhraseProgression.toggle()
                    } label: {
                        Text(state.followPhraseProgression ? "進行連動ON" : "この進行で鳴らす")
                            .font(.system(size: 10 * min(textScale, 1.15), weight: .bold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 1.5)
                            .background(
                                Capsule()
                                    .fill(state.followPhraseProgression
                                          ? Color(red: 0.16, green: 0.62, blue: 0.42)
                                          : theme.controlBackground)
                                    .overlay(
                                        Capsule()
                                            .stroke(state.followPhraseProgression
                                                    ? Color(red: 0.22, green: 0.78, blue: 0.54)
                                                    : theme.controlBorder, lineWidth: 1)
                                    )
                            )
                            .foregroundStyle(state.followPhraseProgression ? Color.white : theme.primaryText)
                    }
                    .buttonStyle(.plain)
                    .help("このフレーズ内蔵のコード進行でバッキングを自動連動再生")
                }

                Text(grooveLabel(item.defaultGrooveRhythm))
                    .font(.system(size: 10 * min(textScale, 1.15), weight: .semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule()
                            .fill(theme.controlBackground)
                            .overlay(Capsule().stroke(theme.controlBorder, lineWidth: 1))
                    )
                    .foregroundStyle(theme.secondaryText)

                if state.settings.grooveFeel == .shuffle && item.defaultGrooveRhythm == .eighth {
                    Text("ハネ再生")
                        .font(.system(size: 9.5 * min(textScale, 1.15), weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(Color.orange.opacity(0.20)))
                        .foregroundStyle(Color.orange)
                }

                if state.tabColorHighlight {
                    Divider().frame(height: 11)
                    HStack(spacing: 9) {
                        tabLegendDot(color: Color(red: 0.90, green: 0.25, blue: 0.25), label: "R")
                        tabLegendDot(color: theme.isDark ? Color(red: 0.96, green: 0.76, blue: 0.18) : Color(red: 0.80, green: 0.52, blue: 0.04), label: "コードトーン")
                        if !state.activeContext.secondaryPitchClasses.isEmpty {
                            tabLegendDot(color: theme.isDark ? Color(red: 0.26, green: 0.82, blue: 0.92) : Color(red: 0.06, green: 0.55, blue: 0.70), label: "重ね音")
                        }
                        HStack(spacing: 3) {
                            Circle()
                                .stroke(theme.secondaryText.opacity(0.65), style: StrokeStyle(lineWidth: 1.0, dash: [2, 1.5]))
                                .frame(width: 6.5, height: 6.5)
                            Text("経過音")
                                .font(.system(size: 9.5 * min(textScale, 1.15), weight: .medium))
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                }

                Spacer(minLength: 6)

                // Technique notation popover button (?)
                Button {
                    showTechniqueLegend.toggle()
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("奏法記号ガイドを表示")
                .popover(isPresented: $showTechniqueLegend, arrowEdge: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(state.settings.instrument == .guitar ? "ギターTAB 奏法記号" : "ベースTAB 奏法記号")
                            .font(.system(size: 12, weight: .bold))
                        Divider()
                        if state.settings.instrument == .guitar {
                            Text("b / ½b / ¼ ： チョーキング（全音 / 半音 / クォーター）")
                            Text("h / p ： ハンマリング / プリング（レガート）")
                            Text("/ ： スライドイン")
                            Text("T ： タッピング")
                            Text("x ： ゴーストノート（ブラッシング）")
                            Text("~ ： ビブラート")
                        } else {
                            Text("T / P ： スラップ（サム / プル）")
                            Text("Td / Tu ： ダブルサム（ダウン / アップ）")
                            Text("x ： ゴーストノート（ミュート音）")
                            Text("h / p ： ハンマリング / プリング")
                            Text("/ ： スライドイン")
                            Text("~ ： ビブラート")
                        }
                    }
                    .font(.system(size: 11))
                    .padding(12)
                    .frame(minWidth: 260, alignment: .leading)
                }
            }

            // Responsive Variable-Width Beat-Proportional TAB Staves
            VStack(alignment: .leading, spacing: 10) {
                ForEach(0..<rowCount, id: \.self) { rowIdx in
                    let startBar = rowIdx * barsPerRow
                    let endBar = min(startBar + barsPerRow, totalBars)
                    let barsInRow = max(1, endBar - startBar)
                    let rowSteps = resolved.filter { step in
                        let bar = Int(floor((step.beatPosition + 0.001) / 4.0))
                        return bar >= startBar && bar < endBar
                    }
                    let rowBarWidths = computeBarWidths(
                        startBar: startBar,
                        barsInRow: barsInRow,
                        minBarWidths: minBarWidths,
                        usableWidth: usableWidth
                    )
                    tabRowView(
                        rowSteps: rowSteps,
                        startBar: startBar,
                        barsInRow: barsInRow,
                        barWidths: rowBarWidths,
                        clefColumnWidth: clefColumnWidth,
                        stringLabelWidth: stringLabelWidth,
                        leftHeaderWidth: leftHeaderWidth,
                        stringNames: stringNames,
                        phraseChordBars: phraseChordBars,
                        isFirstRow: rowIdx == 0,
                        isLastRow: rowIdx == rowCount - 1
                    )
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(theme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(theme.cardBorder, lineWidth: 1)
                )
        )
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { containerWidth = geo.size.width }
                    .onChange(of: geo.size.width) { _, newW in
                        containerWidth = newW
                    }
            }
        )
    }

    /// Allocates proportional widths to each bar in a row based on true subdivision slots and token width, guaranteeing collision-free 16th notes & wide slap tokens ("9Td", "12Tu").
    private func computeBarWidths(
        startBar: Int,
        barsInRow: Int,
        minBarWidths: [CGFloat],
        usableWidth: CGFloat
    ) -> [CGFloat] {
        let mins: [CGFloat] = (0..<barsInRow).map { offset in
            let idx = startBar + offset
            return idx < minBarWidths.count ? minBarWidths[idx] : 200.0
        }
        if barsInRow == 1 {
            let w = max(min(max(usableWidth * 0.56, 300.0), 480.0), mins[0])
            return [w]
        }
        let totalMin = max(mins.reduce(0, +), 1.0)
        if totalMin >= usableWidth {
            return mins
        }
        // Distribute any leftover horizontal space proportionally to each bar's required minimum width
        let scale = usableWidth / totalMin
        return mins.map { $0 * scale }
    }

    @ViewBuilder
    private func tabRowView(
        rowSteps: [ResolvedLickStep],
        startBar: Int,
        barsInRow: Int,
        barWidths: [CGFloat],
        clefColumnWidth: CGFloat,
        stringLabelWidth: CGFloat,
        leftHeaderWidth: CGFloat,
        stringNames: [String],
        phraseChordBars: [ChordBar]?,
        isFirstRow: Bool,
        isLastRow: Bool
    ) -> some View {
        let stringCount = stringNames.count
        let showDegrees = state.tabShowDegrees
        let hasChordHeader = (phraseChordBars != nil)
        let hasUpperLane = rowSteps.contains { step in
            step.notes.contains { $0.upperTechnique != nil || $0.hasVibrato }
        }
        let showRepeats = state.loopLickPreview
        let timeSigExtra: CGFloat = isFirstRow ? 18.0 : 0.0
        let repeatStartExtra: CGFloat = (showRepeats && isFirstRow) ? 10.0 : 0.0
        let repeatEndExtra: CGFloat = (showRepeats && isLastRow) ? 10.0 : 0.0

        let stringSpacing: CGFloat = (showDegrees ? 21.5 : 15.5) * min(textScale, 1.18)
        let chordRowHeight: CGFloat = hasChordHeader ? 15.0 : 0.0
        let beatRowY: CGFloat = chordRowHeight + 8.0
        let upperLaneY: CGFloat = beatRowY + 13.5
        let topPad: CGFloat = (hasUpperLane ? (upperLaneY + 13.0) : (beatRowY + 14.0))
        let staffHeight = CGFloat(stringCount - 1) * stringSpacing
        let stemAreaHeight: CGFloat = showDegrees ? 40.0 : 34.0
        let totalCanvasHeight = topPad + staffHeight + stemAreaHeight + 4.0

        // Cumulative X offsets for variable-width bars
        let barStartXs: [CGFloat] = {
            var starts: [CGFloat] = []
            var acc: CGFloat = leftHeaderWidth
            for (idx, w) in barWidths.enumerated() {
                starts.append(acc)
                let extra = (idx == 0 ? (timeSigExtra + repeatStartExtra) : 0.0)
                    + (idx == barWidths.count - 1 ? repeatEndExtra : 0.0)
                acc += w + extra
            }
            return starts
        }()
        let staffWidth = barWidths.reduce(0, +) + timeSigExtra + repeatStartExtra + repeatEndExtra
        let padLeft: CGFloat = 18.0
        let padRight: CGFloat = 16.0

        let stepX: (ResolvedLickStep) -> CGFloat = { step in
            let barIndex = Int(floor((step.beatPosition + 0.001) / 4.0))
            let barOffset = max(0, min(barIndex - startBar, barsInRow - 1))
            let bStart = barStartXs[barOffset] + (barOffset == 0 ? (timeSigExtra + repeatStartExtra) : 0.0)
            let bWidth = barWidths[barOffset]
            let innerW = max(bWidth - padLeft - padRight, 56.0)
            let beatInBar = max(0.0, min(step.beatPosition - Double(barIndex * 4), 3.99))
            return bStart + padLeft + CGFloat(beatInBar / 4.0) * innerW
        }

        ScrollView(.horizontal, showsIndicators: false) {
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    let staffLeft = leftHeaderWidth
                    let staffRight = leftHeaderWidth + staffWidth

                    // 1. Subtle horizontal string lines (reduced contrast so fret numbers stand out cleanly)
                    for sIdx in 0..<stringCount {
                        let y = topPad + CGFloat(sIdx) * stringSpacing
                        var p = Path()
                        p.move(to: CGPoint(x: staffLeft, y: y))
                        p.addLine(to: CGPoint(x: staffRight, y: y))
                        ctx.stroke(p, with: .color(theme.fretWireColor.opacity(0.68)), lineWidth: 0.9)
                    }

                    // 2. Variable-width measure barlines + TuxGuitar repeat barlines (|: ... :|) when loop is ON
                    for b in 0...barsInRow {
                        let x = (b < barsInRow) ? barStartXs[b] : staffRight
                        var barPath = Path()
                        barPath.move(to: CGPoint(x: x, y: topPad))
                        barPath.addLine(to: CGPoint(x: x, y: topPad + staffHeight))
                        let isEnd = (b == barsInRow)
                        let width: CGFloat = isEnd ? (isLastRow ? 2.2 : 1.4) : (b == 0 ? 1.6 : 1.1)
                        let opacity: Double = (b == 0 || isEnd) ? 0.62 : 0.40
                        ctx.stroke(barPath, with: .color(theme.primaryText.opacity(opacity)), lineWidth: width)
                    }

                    if showRepeats {
                        let repColor = theme.accentBlue.opacity(0.88)
                        let dotY1 = topPad + staffHeight * 0.34
                        let dotY2 = topPad + staffHeight * 0.66
                        if isFirstRow {
                            let rx = staffLeft + timeSigExtra
                            var thick = Path()
                            thick.move(to: CGPoint(x: rx + 1.5, y: topPad))
                            thick.addLine(to: CGPoint(x: rx + 1.5, y: topPad + staffHeight))
                            ctx.stroke(thick, with: .color(repColor), lineWidth: 2.8)
                            var thin = Path()
                            thin.move(to: CGPoint(x: rx + 5.5, y: topPad))
                            thin.addLine(to: CGPoint(x: rx + 5.5, y: topPad + staffHeight))
                            ctx.stroke(thin, with: .color(repColor), lineWidth: 1.0)
                            ctx.fill(Path(ellipseIn: CGRect(x: rx + 8.5, y: dotY1 - 2.0, width: 4.0, height: 4.0)), with: .color(repColor))
                            ctx.fill(Path(ellipseIn: CGRect(x: rx + 8.5, y: dotY2 - 2.0, width: 4.0, height: 4.0)), with: .color(repColor))
                        }
                        if isLastRow {
                            let rx = staffRight
                            var thick = Path()
                            thick.move(to: CGPoint(x: rx - 1.5, y: topPad))
                            thick.addLine(to: CGPoint(x: rx - 1.5, y: topPad + staffHeight))
                            ctx.stroke(thick, with: .color(repColor), lineWidth: 2.8)
                            var thin = Path()
                            thin.move(to: CGPoint(x: rx - 5.5, y: topPad))
                            thin.addLine(to: CGPoint(x: rx - 5.5, y: topPad + staffHeight))
                            ctx.stroke(thin, with: .color(repColor), lineWidth: 1.0)
                            ctx.fill(Path(ellipseIn: CGRect(x: rx - 12.5, y: dotY1 - 2.0, width: 4.0, height: 4.0)), with: .color(repColor))
                            ctx.fill(Path(ellipseIn: CGRect(x: rx - 12.5, y: dotY2 - 2.0, width: 4.0, height: 4.0)), with: .color(repColor))
                        }
                    }

                    // 2.5. TuxGuitar-style vector articulations: H/P slurs, directional slides, bend arrows, and vibrato waves
                    let articColor = theme.primaryText.opacity(0.76)
                    let bendColor = theme.isDark ? Color(red: 0.98, green: 0.74, blue: 0.26) : Color(red: 0.78, green: 0.44, blue: 0.04)

                    for sIdx in 0..<rowSteps.count {
                        let step = rowSteps[sIdx]
                        guard !step.isRest else { continue }
                        let x1 = stepX(step)

                        // Vibrato wavy line (~) in upper lane
                        if step.notes.contains(where: { $0.hasVibrato }) {
                            var wave = Path()
                            let waveW: CGFloat = 15.0
                            let startWX = x1 - waveW * 0.5
                            let waveY = upperLaneY
                            wave.move(to: CGPoint(x: startWX, y: waveY))
                            let segs = 5
                            for k in 1...segs {
                                let px = startWX + waveW * CGFloat(k) / CGFloat(segs)
                                let py = waveY + (k % 2 == 1 ? -2.2 : 2.2)
                                wave.addLine(to: CGPoint(x: px, y: py))
                            }
                            ctx.stroke(wave, with: .color(articColor), style: StrokeStyle(lineWidth: 1.3, lineCap: .round, lineJoin: .round))
                        }

                        for note in step.notes {
                            let y1 = topPad + CGFloat(note.stringIndex) * stringSpacing

                            // Hammer-on / Pull-off slur arc (⌒)
                            if let art = note.articulation, (art == .hammerOn || art == .pullOff) {
                                // Find next non-rest step on the same string in this row
                                var targetX: CGFloat? = nil
                                for nextIdx in (sIdx + 1)..<rowSteps.count {
                                    let nextStep = rowSteps[nextIdx]
                                    if nextStep.isRest { break }
                                    if nextStep.notes.contains(where: { $0.stringIndex == note.stringIndex }) {
                                        targetX = stepX(nextStep)
                                    }
                                    break
                                }
                                let x2 = targetX ?? (x1 + 16.0)
                                let arcY = y1 - 6.5
                                let ctrlY = arcY - min(max((x2 - x1) * 0.22, 5.5), 10.0)
                                var slur = Path()
                                slur.move(to: CGPoint(x: x1 + 3.0, y: arcY))
                                slur.addQuadCurve(
                                    to: CGPoint(x: x2 - 3.0, y: arcY),
                                    control: CGPoint(x: (x1 + x2) * 0.5, y: ctrlY)
                                )
                                ctx.stroke(slur, with: .color(articColor), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                            }

                            // Directional Slide line (／ up or ＼ down)
                            if note.articulation == .slide {
                                var nextSameString: (x: CGFloat, fret: Int)? = nil
                                for nextIdx in (sIdx + 1)..<rowSteps.count {
                                    let nextStep = rowSteps[nextIdx]
                                    if nextStep.isRest { break }
                                    if let match = nextStep.notes.first(where: { $0.stringIndex == note.stringIndex }) {
                                        nextSameString = (stepX(nextStep), match.fret)
                                    }
                                    break
                                }
                                var slidePath = Path()
                                if let target = nextSameString {
                                    let ascending = target.fret >= note.fret
                                    let dy: CGFloat = ascending ? 3.2 : -3.2
                                    slidePath.move(to: CGPoint(x: x1 + 7.5, y: y1 + dy))
                                    slidePath.addLine(to: CGPoint(x: target.x - 7.5, y: y1 - dy))
                                } else {
                                    // Clean ascending slide-in lead line right before fret
                                    slidePath.move(to: CGPoint(x: x1 - 12.5, y: y1 + 3.8))
                                    slidePath.addLine(to: CGPoint(x: x1 - 6.0, y: y1 - 3.2))
                                }
                                ctx.stroke(slidePath, with: .color(articColor), style: StrokeStyle(lineWidth: 1.35, lineCap: .round))
                            }

                            // Bend curved upward arrow (↑)
                            if note.bendKind != nil {
                                let bx = x1 + 7.0
                                let tipX = bx + 6.0
                                let tipY = y1 - 11.0
                                var bend = Path()
                                bend.move(to: CGPoint(x: bx, y: y1 + 1.0))
                                bend.addQuadCurve(
                                    to: CGPoint(x: tipX, y: tipY),
                                    control: CGPoint(x: bx + 6.0, y: y1 + 0.5)
                                )
                                ctx.stroke(bend, with: .color(bendColor), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                                // Arrowhead
                                var head = Path()
                                head.move(to: CGPoint(x: tipX - 2.6, y: tipY + 3.2))
                                head.addLine(to: CGPoint(x: tipX, y: tipY))
                                head.addLine(to: CGPoint(x: tipX + 2.6, y: tipY + 3.2))
                                ctx.stroke(head, with: .color(bendColor), style: StrokeStyle(lineWidth: 1.25, lineCap: .round, lineJoin: .round))
                            }
                        }
                    }

                    // 3. Sleek stems & rhythm beams below staff (skip rests)
                    let stemTopY = topPad + staffHeight + 7.5
                    let stemBottomY = stemTopY + 17.5
                    let stemColor = theme.primaryText.opacity(0.76)

                    for step in rowSteps where !step.isRest {
                        let x = stepX(step)
                        var stem = Path()
                        if step.rhythm == .half {
                            stem.move(to: CGPoint(x: x, y: stemTopY + 4.5))
                            stem.addLine(to: CGPoint(x: x, y: stemBottomY))
                            ctx.stroke(stem, with: .color(stemColor), lineWidth: 1.2)
                            let hollow = Path(ellipseIn: CGRect(x: x - 3.2, y: stemTopY - 1.0, width: 6.4, height: 5.5))
                            ctx.stroke(hollow, with: .color(stemColor), lineWidth: 1.2)
                        } else {
                            stem.move(to: CGPoint(x: x, y: stemTopY))
                            stem.addLine(to: CGPoint(x: x, y: stemBottomY))
                            ctx.stroke(stem, with: .color(stemColor), lineWidth: 1.2)
                        }
                    }

                    var i = 0
                    while i < rowSteps.count {
                        let r = rowSteps[i].rhythm
                        if rowSteps[i].isRest || r.beamCount == 0 {
                            i += 1
                            continue
                        }

                        let groupMaxSize: Int
                        switch r {
                        case .triplet: groupMaxSize = 3
                        case .sixteenth: groupMaxSize = 4
                        case .eighth: groupMaxSize = 2
                        default: groupMaxSize = 1
                        }

                        let barOfI = Int(floor((rowSteps[i].beatPosition + 0.001) / 4.0))
                        let beatOfI = Int(floor(rowSteps[i].beatPosition + 0.001))

                        // Standard music engraving for shuffle middle-rest triplets ([note, rest, note] in 1 beat):
                        // connect 1st and 3rd triplet stems with a continuous beam across the middle rest.
                        if r == .triplet,
                           i + 2 < rowSteps.count,
                           rowSteps[i + 1].isRest,
                           rowSteps[i + 1].rhythm == .triplet,
                           !rowSteps[i + 2].isRest,
                           rowSteps[i + 2].rhythm == .triplet,
                           Int(floor((rowSteps[i + 2].beatPosition + 0.001) / 4.0)) == barOfI,
                           Int(floor(rowSteps[i + 2].beatPosition + 0.001)) == beatOfI {
                            let startX = stepX(rowSteps[i])
                            let endX = stepX(rowSteps[i + 2])
                            var beam1 = Path()
                            beam1.move(to: CGPoint(x: startX - 0.5, y: stemBottomY))
                            beam1.addLine(to: CGPoint(x: endX + 0.5, y: stemBottomY))
                            ctx.stroke(beam1, with: .color(stemColor), lineWidth: 2.2)
                            i += 3
                            continue
                        }

                        // Group consecutive beamable notes within the same beat.
                        // Standard music engraving: mix .eighth and .sixteenth inside 1 beat with a continuous primary beam
                        // and partial secondary beams for 16th segments (e.g., 16+16+8 -> |===+---|).
                        let isMixedDuple = (r == .eighth || r == .sixteenth)
                        var j = i + 1
                        while j < rowSteps.count
                                && !rowSteps[j].isRest
                                && (j - i) < (isMixedDuple ? 4 : groupMaxSize)
                                && (isMixedDuple
                                    ? (rowSteps[j].rhythm == .eighth || rowSteps[j].rhythm == .sixteenth)
                                    : (rowSteps[j].rhythm == r))
                                && Int(floor((rowSteps[j].beatPosition + 0.001) / 4.0)) == barOfI
                                && Int(floor(rowSteps[j].beatPosition + 0.001)) == beatOfI {
                            j += 1
                        }

                        let startX = stepX(rowSteps[i])
                        let endX = stepX(rowSteps[j - 1])

                        if j - i >= 2 {
                            // Primary 8th/triplet beam spanning the whole beat group
                            var beam1 = Path()
                            beam1.move(to: CGPoint(x: startX - 0.5, y: stemBottomY))
                            beam1.addLine(to: CGPoint(x: endX + 0.5, y: stemBottomY))
                            ctx.stroke(beam1, with: .color(stemColor), lineWidth: 2.2)

                            // Secondary 16th partial beams for every 16th-note run inside the beat
                            if isMixedDuple {
                                var k = i
                                while k < j {
                                    if rowSteps[k].rhythm == .sixteenth {
                                        var m = k + 1
                                        while m < j && rowSteps[m].rhythm == .sixteenth {
                                            m += 1
                                        }
                                        let sx = stepX(rowSteps[k])
                                        let ex: CGFloat
                                        if m - k >= 2 {
                                            ex = stepX(rowSteps[m - 1])
                                        } else {
                                            // Single 16th adjacent to an 8th: short inward half-beam stub
                                            let pointRight = (k == i)
                                            ex = pointRight ? (sx + 7.5) : (sx - 7.5)
                                        }
                                        var beam2 = Path()
                                        beam2.move(to: CGPoint(x: min(sx, ex) - 0.5, y: stemBottomY - 4.2))
                                        beam2.addLine(to: CGPoint(x: max(sx, ex) + 0.5, y: stemBottomY - 4.2))
                                        ctx.stroke(beam2, with: .color(stemColor), lineWidth: 1.8)
                                        k = m
                                    } else {
                                        k += 1
                                    }
                                }
                            }
                        } else {
                            var flag = Path()
                            flag.move(to: CGPoint(x: startX, y: stemBottomY))
                            flag.addLine(to: CGPoint(x: startX + 7.0, y: stemBottomY - 4.5))
                            ctx.stroke(flag, with: .color(stemColor), lineWidth: 1.5)
                            if r.beamCount >= 2 {
                                var flag2 = Path()
                                flag2.move(to: CGPoint(x: startX, y: stemBottomY - 4.2))
                                flag2.addLine(to: CGPoint(x: startX + 7.0, y: stemBottomY - 8.7))
                                ctx.stroke(flag2, with: .color(stemColor), lineWidth: 1.5)
                            }
                        }

                        i = j
                    }
                }
                .frame(width: leftHeaderWidth + staffWidth + 6, height: totalCanvasHeight)

                // Subtle measure numbers (1, 2, 3, 4...) at top-left of each bar
                ForEach(0..<barsInRow, id: \.self) { b in
                    let measureNum = startBar + b + 1
                    Text("\(measureNum)")
                        .font(.system(size: 8.5 * min(textScale, 1.12), weight: .semibold, design: .monospaced))
                        .foregroundStyle(theme.secondaryText.opacity(0.55))
                        .position(x: barStartXs[b] + 6, y: topPad - 8)
                }

                // Optional bar-by-bar chord labels above staff (for chordProgression phrases)
                if let chordBars = phraseChordBars {
                    ForEach(0..<barsInRow, id: \.self) { b in
                        let absBar = startBar + b
                        if absBar < chordBars.count {
                            let bar = chordBars[absBar]
                            let label: String = {
                                switch state.settings.chordBarDisplayStyle {
                                case .chordName:
                                    return bar.symbol(preferFlat: state.settings.key.prefersFlats)
                                case .degree:
                                    return bar.romanDegreeSymbol(relativeTo: state.settings.key)
                                case .both:
                                    return "\(bar.symbol(preferFlat: state.settings.key.prefersFlats)) (\(bar.romanDegreeSymbol(relativeTo: state.settings.key)))"
                                }
                            }()
                            Text(label)
                                .font(.system(size: 10.5 * min(textScale, 1.18), weight: .bold))
                                .foregroundStyle(theme.isDark ? Color(red: 0.99, green: 0.84, blue: 0.36) : Color(red: 0.72, green: 0.44, blue: 0.04))
                                .position(x: barStartXs[b] + (b == 0 ? (timeSigExtra + repeatStartExtra) : 0.0) + 24, y: 7)
                        }
                    }
                }

                // Vertical TAB clef ("T / A / B") at far left of each staff row
                VStack(spacing: max(1.0, (staffHeight - 36.0) / 3.0)) {
                    Text("T")
                    Text("A")
                    Text("B")
                }
                .font(.system(size: 9.5 * min(textScale, 1.12), weight: .black, design: .rounded))
                .foregroundStyle(theme.secondaryText.opacity(0.62))
                .frame(width: clefColumnWidth, height: staffHeight)
                .position(x: clefColumnWidth * 0.5, y: topPad + staffHeight * 0.5)

                // Stacked 4/4 time signature on Row 1 right after TAB clef
                if isFirstRow {
                    VStack(spacing: -2) {
                        Text("4")
                        Text("4")
                    }
                    .font(.system(size: 13 * min(textScale, 1.12), weight: .heavy, design: .serif))
                    .foregroundStyle(theme.primaryText.opacity(0.72))
                    .position(x: leftHeaderWidth + timeSigExtra * 0.52, y: topPad + staffHeight * 0.5)
                }

                // String name labels on left (e B G D A E / G D A E)
                ForEach(0..<stringCount, id: \.self) { sIdx in
                    Text(stringNames[sIdx])
                        .font(.system(size: 10.5 * min(textScale, 1.18), weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.secondaryText.opacity(0.85))
                        .frame(width: stringLabelWidth, alignment: .trailing)
                        .position(x: clefColumnWidth + stringLabelWidth * 0.5, y: topPad + CGFloat(sIdx) * stringSpacing)
                }

                // Beat markers + Upper technique lane (T/P/T↓/T↑) + H/P & Bend labels + Fret numbers on strings
                ForEach(Array(rowSteps.enumerated()), id: \.element.id) { sIdx, step in
                    let x = stepX(step)
                    let isActiveStep = state.isPreviewingLick && state.activeLickStepIndex == step.id

                    if isActiveStep {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(theme.accentBlue.opacity(theme.isDark ? 0.22 : 0.14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(theme.accentBlue.opacity(0.70), lineWidth: 1.1)
                            )
                            .frame(width: 22, height: staffHeight + 16)
                            .position(x: x, y: topPad + staffHeight * 0.5)
                            .allowsHitTesting(false)
                    }

                    if let beatLabel = beatLabelText(for: step.beatPosition, rhythm: step.rhythm) {
                        Text(beatLabel)
                            .font(.system(size: 9 * min(textScale, 1.15), weight: (isActiveStep || beatLabel.first?.isNumber == true) ? .bold : .medium, design: .monospaced))
                            .foregroundStyle(isActiveStep ? Color.orange : (beatLabel.first?.isNumber == true ? theme.accentBlue : theme.secondaryText.opacity(0.68)))
                            .position(x: x, y: beatRowY)
                    }

                    // Upper lane slap / tapping badge (T / P / T↓ / T↑)
                    if let upperTech = step.notes.compactMap(\.upperTechnique).first {
                        Text(upperTech.badgeText)
                            .font(.system(size: 8.5 * min(textScale, 1.12), weight: .heavy, design: .monospaced))
                            .foregroundStyle(upperTech == .pop
                                             ? (theme.isDark ? Color(red: 0.98, green: 0.72, blue: 0.34) : Color(red: 0.76, green: 0.42, blue: 0.04))
                                             : (theme.isDark ? Color(red: 0.48, green: 0.86, blue: 0.98) : Color(red: 0.06, green: 0.48, blue: 0.68)))
                            .padding(.horizontal, 2.5)
                            .padding(.vertical, 0.5)
                            .background(
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(theme.controlBackground.opacity(0.85))
                            )
                            .position(x: x, y: upperLaneY)
                    }

                    if step.isRest {
                        // Crisp vector-drawn rest glyph (avoids missing Unicode musical symbol tofu on macOS)
                        RestGlyphView(
                            rhythm: step.rhythm,
                            color: isActiveStep ? Color.orange : theme.secondaryText,
                            scale: min(textScale, 1.2)
                        )
                        .padding(.horizontal, 3)
                        .background(theme.cardBackground)
                        .position(x: x, y: topPad + staffHeight * 0.5)
                    } else {
                        ForEach(Array(step.notes.enumerated()), id: \.offset) { _, note in
                            let y = topPad + CGFloat(note.stringIndex) * stringSpacing

                            // Small "H" / "P" label at slur apex
                            if let art = note.articulation, let slurText = art.slurLabel {
                                let nextX: CGFloat = {
                                    if sIdx + 1 < rowSteps.count, !rowSteps[sIdx + 1].isRest,
                                       rowSteps[sIdx + 1].notes.contains(where: { $0.stringIndex == note.stringIndex }) {
                                        return stepX(rowSteps[sIdx + 1])
                                    }
                                    return x + 16.0
                                }()
                                Text(slurText)
                                    .font(.system(size: 7.5 * min(textScale, 1.1), weight: .heavy, design: .rounded))
                                    .foregroundStyle(theme.secondaryText)
                                    .position(x: (x + nextX) * 0.5, y: y - 13.5)
                            }

                            // Bend amount label ("full" / "½" / "¼") at bend arrow tip
                            if let bend = note.bendKind {
                                Text(bend.label)
                                    .font(.system(size: 7.5 * min(textScale, 1.1), weight: .bold, design: .rounded))
                                    .foregroundStyle(theme.isDark ? Color(red: 0.98, green: 0.74, blue: 0.26) : Color(red: 0.78, green: 0.44, blue: 0.04))
                                    .position(x: x + 13.5, y: y - 15.5)
                            }

                            tabNoteBadge(note: note, showDegrees: showDegrees, isPlayingNow: isActiveStep)
                                .scaleEffect(isActiveStep ? 1.14 : 1.0)
                                .shadow(color: isActiveStep ? Color.orange.opacity(0.80) : .clear, radius: isActiveStep ? 5 : 0)
                                .position(x: x, y: showDegrees ? (y + 3.5) : y)
                                .animation(.easeOut(duration: 0.08), value: isActiveStep)
                        }
                    }
                }

                // Triplet "3" badges below triplet beam groups
                ForEach(tripletGroupCenters(resolved: rowSteps, xForStep: stepX), id: \.self) { centerX in
                    Text("3")
                        .font(.system(size: 9 * min(textScale, 1.15), weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.accentBlue.opacity(0.88))
                        .position(x: centerX, y: topPad + staffHeight + 31.0)
                }
            }
            .frame(width: leftHeaderWidth + staffWidth + 6, height: totalCanvasHeight)
        }
    }

    private enum TabNoteRole {
        case ghost
        case root
        case chordTone
        case overlayOnly
        case scaleTone
        case outOfScale
    }

    private func noteRole(for note: ResolvedLickNote) -> (role: TabNoteRole, degree: String) {
        let ctx = state.activeContext
        let pc = PitchClass(rawValue: ((note.midiNote % 12) + 12) % 12) ?? .c
        let interval = ctx.root.interval(to: pc)

        let inPrimary = ctx.primaryPitchClasses.contains(pc)
        let isOverlayOnly = ctx.secondaryPitchClasses.contains(pc) && !inPrimary

        let deg: String
        if isOverlayOnly && state.settings.overlayEnabled {
            deg = state.settings.overlayScale.degreeLabel(forInterval: interval)
        } else {
            deg = ctx.scale.degreeLabel(forInterval: interval)
        }

        if note.isGhost {
            return (.ghost, "x")
        }
        if pc == ctx.root {
            return (.root, "R")
        }
        if ctx.chordTonePitchClasses.contains(pc) && (inPrimary || isOverlayOnly) {
            return (.chordTone, deg)
        }
        if isOverlayOnly {
            return (.overlayOnly, deg)
        }
        if inPrimary {
            return (.scaleTone, deg)
        }
        return (.outOfScale, deg)
    }

    @ViewBuilder
    private func tabNoteBadge(note: ResolvedLickNote, showDegrees: Bool, isPlayingNow: Bool = false) -> some View {
        let info = noteRole(for: note)
        let highlight = state.tabColorHighlight
        let rootRed = theme.isDark ? Color(red: 1.0, green: 0.42, blue: 0.42) : Color(red: 0.82, green: 0.16, blue: 0.16)
        let chordAmber = theme.isDark ? Color(red: 0.98, green: 0.78, blue: 0.24) : Color(red: 0.76, green: 0.48, blue: 0.02)
        let overlayCyan = theme.isDark ? Color(red: 0.30, green: 0.84, blue: 0.94) : Color(red: 0.05, green: 0.52, blue: 0.68)

        let textColor: Color = {
            if isPlayingNow { return .white }
            if info.role == .ghost { return theme.secondaryText.opacity(0.80) }
            if info.role == .outOfScale { return theme.secondaryText.opacity(0.68) }
            guard highlight else { return theme.primaryText }
            switch info.role {
            case .root: return rootRed
            case .chordTone: return chordAmber
            case .overlayOnly: return overlayCyan
            case .scaleTone, .ghost, .outOfScale: return theme.primaryText
            }
        }()

        // Clean pro-notation cutout: subtle tint only for Root (or solid orange when playing now)
        let badgeFill: Color = {
            if isPlayingNow { return Color.orange }
            if highlight && info.role == .root {
                return rootRed.opacity(theme.isDark ? 0.18 : 0.12)
            }
            return theme.cardBackground
        }()

        let badgeBorder: Color = {
            if isPlayingNow { return Color.white.opacity(0.9) }
            if info.role == .outOfScale { return theme.secondaryText.opacity(0.42) }
            if highlight && info.role == .root { return rootRed.opacity(0.72) }
            return .clear
        }()

        VStack(spacing: 0) {
            Text(note.pureFretText)
                .font(.system(
                    size: 11.5 * min(textScale, 1.22),
                    weight: (info.role == .ghost || info.role == .outOfScale) ? .medium : (info.role == .root ? .heavy : .bold),
                    design: .monospaced
                ))
                .foregroundStyle(textColor)
                .padding(.horizontal, (isPlayingNow || (highlight && info.role == .root)) ? 3.5 : 2.2)
                .padding(.vertical, (isPlayingNow || (highlight && info.role == .root)) ? 0.5 : 0)
                .background(
                    RoundedRectangle(cornerRadius: (isPlayingNow || info.role == .root) ? 6 : 3)
                        .fill(theme.cardBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: (isPlayingNow || info.role == .root) ? 6 : 3)
                                .fill(badgeFill)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: (isPlayingNow || info.role == .root) ? 6 : 3)
                                .stroke(
                                    badgeBorder,
                                    style: info.role == .outOfScale
                                        ? StrokeStyle(lineWidth: 0.85, dash: [2.2, 1.8])
                                        : StrokeStyle(lineWidth: 1.0)
                                )
                        )
                )

            if showDegrees {
                Text(info.degree)
                    .font(.system(size: 8.5 * min(textScale, 1.15), weight: info.role == .root ? .heavy : .bold, design: .monospaced))
                    .foregroundStyle(
                        (info.role == .ghost || info.role == .outOfScale) ? theme.secondaryText.opacity(0.6) :
                        (highlight && info.role == .root ? rootRed :
                         (highlight && info.role == .chordTone ? chordAmber :
                          (highlight && info.role == .overlayOnly ? overlayCyan : theme.secondaryText)))
                    )
                    .padding(.horizontal, 1.5)
                    .background(theme.cardBackground.opacity(0.92))
            }
        }
    }

    @ViewBuilder
    private func tabLegendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(label)
                .font(.system(size: 9.5 * min(textScale, 1.15), weight: .semibold))
                .foregroundStyle(theme.secondaryText)
        }
    }

    private func grooveLabel(_ rhythm: LickRhythm) -> String {
        switch rhythm {
        case .quarter: return "♩ 4分音符"
        case .eighth: return "♪ 8分音符"
        case .triplet: return "♪³ 3連符"
        case .sixteenth: return "♬ 16分音符"
        case .half: return "2分音符"
        }
    }

    private func beatLabelText(for beatPosition: Double, rhythm: LickRhythm) -> String? {
        let nearestInt = beatPosition.rounded()
        if abs(beatPosition - nearestInt) < 0.03 {
            let beatNum = (Int(nearestInt) % 4) + 1
            return "\(beatNum)"
        }
        let frac = beatPosition - floor(beatPosition)
        if abs(frac - 0.5) < 0.04 {
            return "&"
        }
        if rhythm == .sixteenth {
            if abs(frac - 0.25) < 0.04 { return "e" }
            if abs(frac - 0.75) < 0.04 { return "a" }
        }
        return nil
    }

    private func tripletGroupCenters(resolved: [ResolvedLickStep], xForStep: (ResolvedLickStep) -> CGFloat) -> [CGFloat] {
        var centers: [CGFloat] = []
        var i = 0
        while i < resolved.count {
            if resolved[i].rhythm == .triplet {
                let startBar = Int(floor((resolved[i].beatPosition + 0.001) / 4.0))
                var j = i + 1
                while j < resolved.count
                        && (j - i) < 3
                        && resolved[j].rhythm == .triplet
                        && Int(floor((resolved[j].beatPosition + 0.001) / 4.0)) == startBar {
                    j += 1
                }
                if j - i == 3 {
                    let midX = (xForStep(resolved[i]) + xForStep(resolved[j - 1])) * 0.5
                    centers.append(midX)
                }
                i = j
            } else {
                i += 1
            }
        }
        return centers
    }
}

/// Crisp vector-drawn musical rest symbols (2分・4分・8分・16分休符).
/// Avoids macOS system font missing-glyph `[?]` tofu for U+1D13C..1D13F.
private struct RestGlyphView: View {
    let rhythm: LickRhythm
    let color: Color
    let scale: CGFloat

    var body: some View {
        let w: CGFloat = 14 * scale
        let h: CGFloat = 18 * scale
        Canvas { ctx, size in
            let strokeStyle = StrokeStyle(lineWidth: 1.6 * scale, lineCap: .round, lineJoin: .round)
            switch rhythm {
            case .half:
                // Half rest: solid rectangle sitting on a horizontal line
                let lineY = size.height * 0.62
                var base = Path()
                base.move(to: CGPoint(x: size.width * 0.1, y: lineY))
                base.addLine(to: CGPoint(x: size.width * 0.9, y: lineY))
                ctx.stroke(base, with: .color(color), lineWidth: 1.2 * scale)
                let rect = CGRect(
                    x: size.width * 0.24,
                    y: lineY - size.height * 0.24,
                    width: size.width * 0.52,
                    height: size.height * 0.24
                )
                ctx.fill(Path(rect), with: .color(color))

            case .quarter:
                // Quarter rest: classic zig-zag + bottom hook
                var p = Path()
                p.move(to: CGPoint(x: size.width * 0.36, y: size.height * 0.10))
                p.addLine(to: CGPoint(x: size.width * 0.68, y: size.height * 0.34))
                p.addLine(to: CGPoint(x: size.width * 0.32, y: size.height * 0.54))
                p.addLine(to: CGPoint(x: size.width * 0.66, y: size.height * 0.74))
                p.addQuadCurve(
                    to: CGPoint(x: size.width * 0.44, y: size.height * 0.92),
                    control: CGPoint(x: size.width * 0.24, y: size.height * 0.80)
                )
                ctx.stroke(p, with: .color(color), style: strokeStyle)

            case .eighth, .triplet:
                // Eighth rest: diagonal stem + single round flag
                var stem = Path()
                stem.move(to: CGPoint(x: size.width * 0.66, y: size.height * 0.24))
                stem.addLine(to: CGPoint(x: size.width * 0.40, y: size.height * 0.86))
                ctx.stroke(stem, with: .color(color), style: strokeStyle)
                var hook = Path()
                hook.move(to: CGPoint(x: size.width * 0.30, y: size.height * 0.30))
                hook.addQuadCurve(
                    to: CGPoint(x: size.width * 0.65, y: size.height * 0.24),
                    control: CGPoint(x: size.width * 0.48, y: size.height * 0.38)
                )
                ctx.stroke(hook, with: .color(color), style: strokeStyle)
                let dot = Path(ellipseIn: CGRect(
                    x: size.width * 0.24,
                    y: size.height * 0.22,
                    width: 3.4 * scale,
                    height: 3.4 * scale
                ))
                ctx.fill(dot, with: .color(color))

            case .sixteenth:
                // Sixteenth rest: diagonal stem + double round flags
                var stem = Path()
                stem.move(to: CGPoint(x: size.width * 0.70, y: size.height * 0.16))
                stem.addLine(to: CGPoint(x: size.width * 0.38, y: size.height * 0.90))
                ctx.stroke(stem, with: .color(color), style: strokeStyle)
                for (yDot, yStem) in [(0.16, 0.20), (0.44, 0.48)] {
                    var hook = Path()
                    hook.move(to: CGPoint(x: size.width * 0.28, y: size.height * (yDot + 0.06)))
                    hook.addQuadCurve(
                        to: CGPoint(x: size.width * (yStem < 0.3 ? 0.68 : 0.56), y: size.height * yStem),
                        control: CGPoint(x: size.width * 0.46, y: size.height * (yDot + 0.14))
                    )
                    ctx.stroke(hook, with: .color(color), style: strokeStyle)
                    let dot = Path(ellipseIn: CGRect(
                        x: size.width * 0.20,
                        y: size.height * yDot,
                        width: 3.2 * scale,
                        height: 3.2 * scale
                    ))
                    ctx.fill(dot, with: .color(color))
                }
            }
        }
        .frame(width: w, height: h)
    }
}
