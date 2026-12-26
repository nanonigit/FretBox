import FretBoxCore
import SwiftUI

struct LickTabView: View {
    @Bindable var state: AppState
    let item: ScaleTipItem
    let theme: AppTheme
    let textScale: CGFloat

    @State private var containerWidth: CGFloat = 900

    var body: some View {
        let resolved = item.resolvedSteps(
            root: state.activeContext.root,
            instrument: state.settings.instrument,
            constrainedBox: state.selectedBox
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

        let leftLabelWidth: CGFloat = 24.0
        let usableWidth = max(containerWidth - leftLabelWidth - 28.0, 260.0)
        // Responsive multi-row wrapping: 4 bars/row when wide (so 6/8/12 bars wrap cleanly), 2 bars/row when narrow
        let barsPerRow: Int = {
            if totalBars <= 2 { return totalBars }
            if totalBars >= 5 { return usableWidth >= 780 ? 4 : 2 }
            return usableWidth >= 780 ? totalBars : 2
        }()
        let rowCount = Int(ceil(Double(totalBars) / Double(barsPerRow)))
        let barWidth: CGFloat = {
            if barsPerRow == 1 {
                return min(max(usableWidth * 0.52, 280.0), 420.0)
            }
            return max(usableWidth / CGFloat(barsPerRow), 195.0)
        }()

        VStack(alignment: .leading, spacing: 8) {
            // Header row: Title + Bar badge + Groove badge + Preview button
            HStack(spacing: 8) {
                Text("TAB: \(item.lickTitle)")
                    .font(.system(size: 12 * min(textScale, 1.25), weight: .bold))
                    .foregroundStyle(theme.primaryText)

                Text("\(totalBars)小節")
                    .font(.system(size: 10.5 * min(textScale, 1.2), weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule()
                            .fill(theme.accentBlue.opacity(theme.isDark ? 0.24 : 0.14))
                    )
                    .foregroundStyle(theme.isDark ? Color(red: 0.72, green: 0.87, blue: 1.0) : theme.accentBlue)

                if let box = state.selectedBox, let num = state.selectedBoxDisplayNumber {
                    Text("\(num) \(box.startFret)-\(box.endFret)F 運指")
                        .font(.system(size: 10 * min(textScale, 1.2), weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(
                            Capsule()
                                .fill(Color(red: 0.12, green: 0.62, blue: 0.94).opacity(theme.isDark ? 0.28 : 0.16))
                        )
                        .foregroundStyle(theme.isDark ? Color(red: 0.50, green: 0.88, blue: 1.0) : Color(red: 0.05, green: 0.48, blue: 0.78))
                }

                if phraseChordBars != nil {
                    Button {
                        state.followPhraseProgression.toggle()
                    } label: {
                        Text(state.followPhraseProgression ? "進行連動ON" : "この進行で鳴らす")
                            .font(.system(size: 10 * min(textScale, 1.2), weight: .bold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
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
                    .font(.system(size: 10.5 * min(textScale, 1.2), weight: .semibold))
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
                        .font(.system(size: 10 * min(textScale, 1.2), weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(Color.orange.opacity(0.22)))
                        .foregroundStyle(Color.orange)
                }

                Text(state.settings.instrument == .guitar
                     ? "b/½b/¼:ベンド  h/p:レガート  /:スライド  T:タッピング  x:ゴースト"
                     : "T/P:サム/プル  Td/Tu:ダブルサム  x:ゴースト  h/p:レガート  /:スライド")
                    .font(.system(size: 10 * min(textScale, 1.15)))
                    .foregroundStyle(theme.secondaryText.opacity(0.82))
                    .lineLimit(1)

                Spacer(minLength: 6)

                // Color highlight toggle (Root=Red, ChordTone=Yellow, Overlay=Cyan)
                Button {
                    state.tabColorHighlight.toggle()
                } label: {
                    HStack(spacing: 3) {
                        Circle()
                            .fill(Color(red: 0.90, green: 0.26, blue: 0.26))
                            .frame(width: 6.5, height: 6.5)
                        Text("色分け")
                            .font(.system(size: 10.5 * min(textScale, 1.15), weight: .semibold))
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(state.tabColorHighlight
                                  ? Color(red: 0.90, green: 0.26, blue: 0.26).opacity(theme.isDark ? 0.26 : 0.14)
                                  : theme.controlBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(state.tabColorHighlight
                                            ? Color(red: 0.90, green: 0.26, blue: 0.26).opacity(0.75)
                                            : theme.controlBorder, lineWidth: 1)
                            )
                    )
                    .foregroundStyle(state.tabColorHighlight
                                     ? (theme.isDark ? Color(red: 1.0, green: 0.68, blue: 0.68) : Color(red: 0.78, green: 0.16, blue: 0.16))
                                     : theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("ルート(赤)・コードトーン(黄)・重ねスケール音(シアン)を色分け表示")

                // Degree sub-label toggle (R / b3 / 5 / 9 ...)
                Button {
                    state.tabShowDegrees.toggle()
                } label: {
                    Text("度数")
                        .font(.system(size: 10.5 * min(textScale, 1.15), weight: .semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(state.tabShowDegrees
                                      ? theme.accentBlue.opacity(theme.isDark ? 0.35 : 0.18)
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
                            .font(.system(size: 10, weight: .bold))
                        Text("ループ")
                            .font(.system(size: 10.5 * min(textScale, 1.15), weight: .semibold))
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(state.loopLickPreview
                                  ? theme.accentBlue.opacity(theme.isDark ? 0.35 : 0.18)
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

                // Auto +5 BPM toggle (active when loop is ON)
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
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(isOn
                                      ? Color.orange.opacity(theme.isDark ? 0.28 : 0.16)
                                      : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(isOn ? Color.orange.opacity(0.85) : theme.controlBorder, lineWidth: 1)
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
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(state.countInEnabled
                                      ? theme.accentBlue.opacity(theme.isDark ? 0.30 : 0.16)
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
                            .font(.system(size: 11.5 * min(textScale, 1.2), weight: .bold))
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
                .help("現在のキーとテンポ（\(state.settings.bpm) BPM）でフレーズを試聴")
            }

            // Compact color legend when color highlight is active
            if state.tabColorHighlight {
                HStack(spacing: 12) {
                    tabLegendDot(color: Color(red: 0.90, green: 0.25, blue: 0.25), label: "R（ルート）")
                    tabLegendDot(color: theme.isDark ? Color(red: 0.96, green: 0.76, blue: 0.18) : Color(red: 0.82, green: 0.56, blue: 0.04), label: "コードトーン")
                    if !state.activeContext.secondaryPitchClasses.isEmpty {
                        tabLegendDot(color: theme.isDark ? Color(red: 0.26, green: 0.82, blue: 0.92) : Color(red: 0.06, green: 0.55, blue: 0.70), label: "重ねスケール音")
                    }
                    tabLegendDot(color: theme.secondaryText.opacity(0.65), label: "経過音（スケール外・点線）")
                    Spacer()
                }
                .padding(.top, -2)
            }

            // Responsive Beat-Proportional TAB Staves (1 row when wide, 2x2 when narrow, equal bar widths)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(0..<rowCount, id: \.self) { rowIdx in
                    let startBar = rowIdx * barsPerRow
                    let endBar = min(startBar + barsPerRow, totalBars)
                    let barsInRow = max(1, endBar - startBar)
                    let rowSteps = resolved.filter { step in
                        let bar = Int(floor((step.beatPosition + 0.001) / 4.0))
                        return bar >= startBar && bar < endBar
                    }
                    tabRowView(
                        rowSteps: rowSteps,
                        startBar: startBar,
                        barsInRow: barsInRow,
                        barWidth: barWidth,
                        leftLabelWidth: leftLabelWidth,
                        stringNames: stringNames,
                        phraseChordBars: phraseChordBars,
                        isLastRow: rowIdx == rowCount - 1
                    )
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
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

    @ViewBuilder
    private func tabRowView(
        rowSteps: [ResolvedLickStep],
        startBar: Int,
        barsInRow: Int,
        barWidth: CGFloat,
        leftLabelWidth: CGFloat,
        stringNames: [String],
        phraseChordBars: [ChordBar]?,
        isLastRow: Bool
    ) -> some View {
        let stringCount = stringNames.count
        let showDegrees = state.tabShowDegrees
        let hasChordHeader = (phraseChordBars != nil)
        let stringSpacing: CGFloat = (showDegrees ? 21.5 : 15.0) * min(textScale, 1.18)
        let topPad: CGFloat = hasChordHeader ? 31.0 : 17.0
        let staffHeight = CGFloat(stringCount - 1) * stringSpacing
        let stemAreaHeight: CGFloat = showDegrees ? 42.0 : 36.0
        let totalCanvasHeight = topPad + staffHeight + stemAreaHeight + 4.0

        let staffWidth = CGFloat(barsInRow) * barWidth
        let padLeft: CGFloat = 18.0
        let padRight: CGFloat = 14.0
        let innerBarWidth = max(barWidth - padLeft - padRight, 60.0)

        let stepX: (ResolvedLickStep) -> CGFloat = { step in
            let barIndex = Int(floor((step.beatPosition + 0.001) / 4.0))
            let barOffset = max(0, min(barIndex - startBar, barsInRow - 1))
            let beatInBar = max(0.0, min(step.beatPosition - Double(barIndex * 4), 3.99))
            return leftLabelWidth + CGFloat(barOffset) * barWidth + padLeft + CGFloat(beatInBar / 4.0) * innerBarWidth
        }

        ScrollView(.horizontal, showsIndicators: false) {
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    let staffLeft = leftLabelWidth
                    let staffRight = leftLabelWidth + staffWidth

                    // 1. Horizontal string lines
                    for sIdx in 0..<stringCount {
                        let y = topPad + CGFloat(sIdx) * stringSpacing
                        var p = Path()
                        p.move(to: CGPoint(x: staffLeft, y: y))
                        p.addLine(to: CGPoint(x: staffRight, y: y))
                        ctx.stroke(p, with: .color(theme.fretWireColor), lineWidth: 1.0)
                    }

                    // 2. Exact equal-width measure barlines (start, internal, and end)
                    for b in 0...barsInRow {
                        let x = staffLeft + CGFloat(b) * barWidth
                        var barPath = Path()
                        barPath.move(to: CGPoint(x: x, y: topPad))
                        barPath.addLine(to: CGPoint(x: x, y: topPad + staffHeight))
                        let isEnd = (b == barsInRow)
                        let width: CGFloat = isEnd ? (isLastRow ? 2.4 : 1.6) : (b == 0 ? 1.8 : 1.4)
                        let opacity: Double = (b == 0 || isEnd) ? 0.65 : 0.48
                        ctx.stroke(barPath, with: .color(theme.primaryText.opacity(opacity)), lineWidth: width)
                    }

                    // 3. Stems & rhythm beams below staff (skip rests)
                    let stemTopY = topPad + staffHeight + 7.0
                    let stemBottomY = stemTopY + 19.0
                    let stemColor = theme.primaryText.opacity(0.85)

                    for step in rowSteps where !step.isRest {
                        let x = stepX(step)
                        var stem = Path()
                        if step.rhythm == .half {
                            stem.move(to: CGPoint(x: x, y: stemTopY + 5.0))
                            stem.addLine(to: CGPoint(x: x, y: stemBottomY))
                            ctx.stroke(stem, with: .color(stemColor), lineWidth: 1.5)
                            let hollow = Path(ellipseIn: CGRect(x: x - 3.5, y: stemTopY - 1.0, width: 7, height: 6))
                            ctx.stroke(hollow, with: .color(stemColor), lineWidth: 1.4)
                        } else {
                            stem.move(to: CGPoint(x: x, y: stemTopY))
                            stem.addLine(to: CGPoint(x: x, y: stemBottomY))
                            ctx.stroke(stem, with: .color(stemColor), lineWidth: 1.5)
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
                            ctx.stroke(beam1, with: .color(stemColor), lineWidth: 3.0)

                            if r.beamCount >= 2 {
                                var beam2 = Path()
                                beam2.move(to: CGPoint(x: startX - 0.5, y: stemBottomY - 5.0))
                                beam2.addLine(to: CGPoint(x: endX + 0.5, y: stemBottomY - 5.0))
                                ctx.stroke(beam2, with: .color(stemColor), lineWidth: 2.5)
                            }
                        } else {
                            var flag = Path()
                            flag.move(to: CGPoint(x: startX, y: stemBottomY))
                            flag.addLine(to: CGPoint(x: startX + 8.0, y: stemBottomY - 5.0))
                            ctx.stroke(flag, with: .color(stemColor), lineWidth: 2.0)
                        }

                        i = j
                    }
                }
                .frame(width: leftLabelWidth + staffWidth + 6, height: totalCanvasHeight)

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
                                .position(x: leftLabelWidth + CGFloat(b) * barWidth + 28, y: 7)
                        }
                    }
                }

                // String name labels on left
                ForEach(0..<stringCount, id: \.self) { sIdx in
                    Text(stringNames[sIdx])
                        .font(.system(size: 11 * min(textScale, 1.2), weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.secondaryText)
                        .frame(width: leftLabelWidth - 4, alignment: .trailing)
                        .position(x: (leftLabelWidth - 4) / 2, y: topPad + CGFloat(sIdx) * stringSpacing)
                }

                // Beat markers on top + Active step vertical playhead + Fret number pills on strings
                ForEach(rowSteps) { step in
                    let x = stepX(step)
                    let isActiveStep = state.isPreviewingLick && state.activeLickStepIndex == step.id

                    if isActiveStep {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(theme.accentBlue.opacity(theme.isDark ? 0.24 : 0.16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(theme.accentBlue.opacity(0.75), lineWidth: 1.2)
                            )
                            .frame(width: 24, height: staffHeight + 18)
                            .position(x: x, y: topPad + staffHeight * 0.5)
                            .allowsHitTesting(false)
                    }

                    if let beatLabel = beatLabelText(for: step.beatPosition, rhythm: step.rhythm) {
                        Text(beatLabel)
                            .font(.system(size: 9.5 * min(textScale, 1.2), weight: (isActiveStep || beatLabel.first?.isNumber == true) ? .bold : .medium, design: .monospaced))
                            .foregroundStyle(isActiveStep ? Color.orange : (beatLabel.first?.isNumber == true ? theme.accentBlue : theme.secondaryText.opacity(0.75)))
                            .position(x: x, y: hasChordHeader ? 20 : 7)
                    }

                    if step.isRest {
                        // Crisp rest symbol centered on staff
                        Text(restSymbol(for: step.rhythm))
                            .font(.system(size: 14 * min(textScale, 1.2), weight: .bold))
                            .foregroundStyle(isActiveStep ? Color.orange : theme.secondaryText)
                            .padding(.horizontal, 3)
                            .background(theme.cardBackground)
                            .position(x: x, y: topPad + staffHeight * 0.5)
                    } else {
                        ForEach(Array(step.notes.enumerated()), id: \.offset) { _, note in
                            let y = topPad + CGFloat(note.stringIndex) * stringSpacing
                            tabNoteBadge(note: note, showDegrees: showDegrees, isPlayingNow: isActiveStep)
                                .scaleEffect(isActiveStep ? 1.16 : 1.0)
                                .shadow(color: isActiveStep ? Color.orange.opacity(0.85) : .clear, radius: isActiveStep ? 5 : 0)
                                .position(x: x, y: showDegrees ? (y + 3.5) : y)
                                .animation(.easeOut(duration: 0.08), value: isActiveStep)
                        }
                    }
                }

                // Triplet "3" badges below triplet beam groups
                ForEach(tripletGroupCenters(resolved: rowSteps, xForStep: stepX), id: \.self) { centerX in
                    Text("3")
                        .font(.system(size: 9.5 * min(textScale, 1.2), weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.accentBlue)
                        .position(x: centerX, y: topPad + staffHeight + 33.0)
                }
            }
            .frame(width: leftLabelWidth + staffWidth + 6, height: totalCanvasHeight)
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
        let rootRed = Color(red: 0.88, green: 0.23, blue: 0.23)
        let chordAmber = theme.isDark ? Color(red: 0.98, green: 0.78, blue: 0.20) : Color(red: 0.78, green: 0.50, blue: 0.02)
        let overlayCyan = theme.isDark ? Color(red: 0.28, green: 0.84, blue: 0.94) : Color(red: 0.05, green: 0.52, blue: 0.68)

        let textColor: Color = {
            if isPlayingNow { return .white }
            if info.role == .ghost { return theme.secondaryText }
            if info.role == .outOfScale { return theme.secondaryText.opacity(0.72) }
            guard highlight else { return theme.primaryText }
            switch info.role {
            case .root: return .white
            case .chordTone: return chordAmber
            case .overlayOnly: return overlayCyan
            case .scaleTone, .ghost, .outOfScale: return theme.primaryText
            }
        }()

        let badgeFill: Color = {
            if isPlayingNow { return Color.orange }
            guard highlight else { return theme.cardBackground }
            switch info.role {
            case .root: return rootRed
            case .chordTone: return chordAmber.opacity(theme.isDark ? 0.20 : 0.16)
            case .overlayOnly: return overlayCyan.opacity(theme.isDark ? 0.22 : 0.14)
            case .scaleTone, .ghost, .outOfScale: return theme.cardBackground
            }
        }()

        let badgeBorder: Color = {
            if isPlayingNow { return Color.white.opacity(0.9) }
            if info.role == .outOfScale { return theme.secondaryText.opacity(0.45) }
            guard highlight else { return .clear }
            switch info.role {
            case .root: return rootRed
            case .chordTone: return chordAmber.opacity(0.70)
            case .overlayOnly: return overlayCyan.opacity(0.75)
            case .scaleTone, .ghost, .outOfScale: return .clear
            }
        }()

        VStack(spacing: 0) {
            Text(note.displayToken)
                .font(.system(size: 11.5 * min(textScale, 1.22), weight: (info.role == .ghost || info.role == .outOfScale) ? .medium : .bold, design: .monospaced))
                .foregroundStyle(textColor)
                .padding(.horizontal, (highlight && info.role != .scaleTone && info.role != .ghost) ? 4 : 2.5)
                .padding(.vertical, (highlight && info.role == .root) ? 0.5 : 0)
                .background(
                    RoundedRectangle(cornerRadius: info.role == .root ? 7 : 4)
                        .fill(badgeFill)
                        .overlay(
                            RoundedRectangle(cornerRadius: info.role == .root ? 7 : 4)
                                .stroke(
                                    badgeBorder,
                                    style: info.role == .outOfScale
                                        ? StrokeStyle(lineWidth: 0.9, dash: [2.5, 2])
                                        : StrokeStyle(lineWidth: 1)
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

    private func restSymbol(for rhythm: LickRhythm) -> String {
        switch rhythm {
        case .half: return "𝄼"
        case .quarter: return "𝄽"
        case .eighth, .triplet: return "𝄾"
        case .sixteenth: return "𝄿"
        }
    }

    private func grooveLabel(_ rhythm: LickRhythm) -> String {
        switch rhythm {
        case .quarter: return "♩ 4分音符"
        case .eighth: return "♪ 8分音符"
        case .triplet: return "♪³ 3連符"
        case .sixteenth: return "♬ 16分音符"
        case .half: return "𝅗𝅥 2分音符"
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
