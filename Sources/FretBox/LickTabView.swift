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

        // Count steps per bar so dense 16th-note bars get proportional extra width & clean wrapping
        let stepsPerBar: [Int] = (0..<totalBars).map { b in
            resolved.filter { Int(floor(($0.beatPosition + 0.001) / 4.0)) == b }.count
        }
        let maxStepsInAnyBar = stepsPerBar.max() ?? 4

        let clefColumnWidth: CGFloat = 14.0
        let stringLabelWidth: CGFloat = 18.0
        let leftHeaderWidth: CGFloat = clefColumnWidth + stringLabelWidth + 6.0
        let usableWidth = max(containerWidth - leftHeaderWidth - 28.0, 260.0)

        // Wrap to 2 bars/row automatically when narrow OR when dense 16th-note bars need breathing room
        let barsPerRow: Int = {
            if totalBars <= 2 { return totalBars }
            if maxStepsInAnyBar >= 12 && usableWidth < 1120 { return 2 }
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
                        stepsPerBar: stepsPerBar,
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

    /// Allocates proportional widths to each bar in a row based on note density, guaranteeing collision-free 16th notes.
    private func computeBarWidths(
        startBar: Int,
        barsInRow: Int,
        stepsPerBar: [Int],
        usableWidth: CGFloat
    ) -> [CGFloat] {
        let counts: [Int] = (0..<barsInRow).map { offset in
            let idx = startBar + offset
            return idx < stepsPerBar.count ? stepsPerBar[idx] : 4
        }
        if barsInRow == 1 {
            let minForDensity = CGFloat(max(counts[0], 4)) * 28.0 + 40.0
            let w = max(min(max(usableWidth * 0.56, 300.0), 480.0), minForDensity)
            return [w]
        }
        let weights = counts.map { CGFloat(max($0, 4)) }
        let totalWeight = max(weights.reduce(0, +), 1.0)
        let minPerBar = counts.map { CGFloat(max($0, 4)) * 24.0 + 36.0 }
        let proportional = weights.map { usableWidth * ($0 / totalWeight) }
        return zip(proportional, minPerBar).map { max($0, $1) }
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
        isLastRow: Bool
    ) -> some View {
        let stringCount = stringNames.count
        let showDegrees = state.tabShowDegrees
        let hasChordHeader = (phraseChordBars != nil)
        let stringSpacing: CGFloat = (showDegrees ? 21.5 : 15.0) * min(textScale, 1.18)
        let topPad: CGFloat = hasChordHeader ? 34.0 : 19.0
        let staffHeight = CGFloat(stringCount - 1) * stringSpacing
        let stemAreaHeight: CGFloat = showDegrees ? 40.0 : 34.0
        let totalCanvasHeight = topPad + staffHeight + stemAreaHeight + 4.0

        // Cumulative X offsets for variable-width bars
        let barStartXs: [CGFloat] = {
            var starts: [CGFloat] = []
            var acc: CGFloat = leftHeaderWidth
            for w in barWidths {
                starts.append(acc)
                acc += w
            }
            return starts
        }()
        let staffWidth = barWidths.reduce(0, +)
        let padLeft: CGFloat = 18.0
        let padRight: CGFloat = 16.0

        let stepX: (ResolvedLickStep) -> CGFloat = { step in
            let barIndex = Int(floor((step.beatPosition + 0.001) / 4.0))
            let barOffset = max(0, min(barIndex - startBar, barsInRow - 1))
            let bStart = barStartXs[barOffset]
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

                    // 2. Variable-width measure barlines (start, internal, and end)
                    for b in 0...barsInRow {
                        let x = (b < barsInRow) ? barStartXs[b] : staffRight
                        var barPath = Path()
                        barPath.move(to: CGPoint(x: x, y: topPad))
                        barPath.addLine(to: CGPoint(x: x, y: topPad + staffHeight))
                        let isEnd = (b == barsInRow)
                        let width: CGFloat = isEnd ? (isLastRow ? 2.2 : 1.4) : (b == 0 ? 1.5 : 1.1)
                        let opacity: Double = (b == 0 || isEnd) ? 0.58 : 0.40
                        ctx.stroke(barPath, with: .color(theme.primaryText.opacity(opacity)), lineWidth: width)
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
                        var j = i + 1
                        while j < rowSteps.count
                                && !rowSteps[j].isRest
                                && (j - i) < groupMaxSize
                                && rowSteps[j].rhythm == r
                                && Int(floor((rowSteps[j].beatPosition + 0.001) / 4.0)) == barOfI
                                && (r == .eighth ? (Int(floor(rowSteps[j].beatPosition + 0.001)) == beatOfI) : true) {
                            j += 1
                        }

                        let startX = stepX(rowSteps[i])
                        let endX = stepX(rowSteps[j - 1])

                        if j - i >= 2 {
                            var beam1 = Path()
                            beam1.move(to: CGPoint(x: startX - 0.5, y: stemBottomY))
                            beam1.addLine(to: CGPoint(x: endX + 0.5, y: stemBottomY))
                            ctx.stroke(beam1, with: .color(stemColor), lineWidth: 2.2)

                            if r.beamCount >= 2 {
                                var beam2 = Path()
                                beam2.move(to: CGPoint(x: startX - 0.5, y: stemBottomY - 4.2))
                                beam2.addLine(to: CGPoint(x: endX + 0.5, y: stemBottomY - 4.2))
                                ctx.stroke(beam2, with: .color(stemColor), lineWidth: 1.8)
                            }
                        } else {
                            var flag = Path()
                            flag.move(to: CGPoint(x: startX, y: stemBottomY))
                            flag.addLine(to: CGPoint(x: startX + 7.0, y: stemBottomY - 4.5))
                            ctx.stroke(flag, with: .color(stemColor), lineWidth: 1.5)
                        }

                        i = j
                    }
                }
                .frame(width: leftHeaderWidth + staffWidth + 6, height: totalCanvasHeight)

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
                                .position(x: barStartXs[b] + 24, y: 7)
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

                // String name labels on left (e B G D A E / G D A E)
                ForEach(0..<stringCount, id: \.self) { sIdx in
                    Text(stringNames[sIdx])
                        .font(.system(size: 10.5 * min(textScale, 1.18), weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.secondaryText.opacity(0.85))
                        .frame(width: stringLabelWidth, alignment: .trailing)
                        .position(x: clefColumnWidth + stringLabelWidth * 0.5, y: topPad + CGFloat(sIdx) * stringSpacing)
                }

                // Beat markers on top + Active step vertical playhead + Fret number pills on strings
                ForEach(rowSteps) { step in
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
                            .position(x: x, y: hasChordHeader ? 22 : 7)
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
            Text(note.displayToken)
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
