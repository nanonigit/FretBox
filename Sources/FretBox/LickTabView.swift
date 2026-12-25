import FretBoxCore
import SwiftUI

struct LickTabView: View {
    @Bindable var state: AppState
    let item: ScaleTipItem
    let theme: AppTheme
    let textScale: CGFloat

    var body: some View {
        let resolved = item.resolvedSteps(
            root: state.activeContext.root,
            instrument: state.settings.instrument
        )
        let stringNames = state.settings.instrument == .guitar
            ? ["e", "B", "G", "D", "A", "E"]
            : ["G", "D", "A", "E"]
        // Split long 3–4 bar licks into clean 2-bar staves (8 beats per row)
        let rows = splitIntoRows(resolved: resolved, beatsPerRow: item.barCount >= 3 ? 8.0 : 16.0)

        VStack(alignment: .leading, spacing: 8) {
            // Header row: Title + Bar badge + Groove badge + Preview button
            HStack(spacing: 8) {
                Text("TAB: \(item.lickTitle)")
                    .font(.system(size: 12 * min(textScale, 1.25), weight: .bold))
                    .foregroundStyle(theme.primaryText)

                Text("\(item.barCount)小節")
                    .font(.system(size: 10.5 * min(textScale, 1.2), weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule()
                            .fill(theme.accentBlue.opacity(theme.isDark ? 0.24 : 0.14))
                    )
                    .foregroundStyle(theme.isDark ? Color(red: 0.72, green: 0.87, blue: 1.0) : theme.accentBlue)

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
                     ? "b:チョーキング  ¼:クォーター  h/p:ハンマリング/プリング  /:スライド  ~:ビブラート"
                     : "h/p:ハンマリング/プリング  /:スライド  ~:ビブラート")
                    .font(.system(size: 10 * min(textScale, 1.15)))
                    .foregroundStyle(theme.secondaryText.opacity(0.82))
                    .lineLimit(1)

                Spacer(minLength: 6)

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

            // Stacked Vector TAB Staves (1 row for 1–2 bars, 2 rows for 4 bars)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(rows.enumerated()), id: \.offset) { rowIdx, rowSteps in
                    tabRowView(
                        rowSteps: rowSteps,
                        stringNames: stringNames,
                        isLastRow: rowIdx == rows.count - 1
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
    }

    @ViewBuilder
    private func tabRowView(
        rowSteps: [ResolvedLickStep],
        stringNames: [String],
        isLastRow: Bool
    ) -> some View {
        let stringCount = stringNames.count
        let stringSpacing: CGFloat = 14.5 * min(textScale, 1.18)
        let topPad: CGFloat = 17.0
        let staffHeight = CGFloat(stringCount - 1) * stringSpacing
        let stemAreaHeight: CGFloat = 36.0
        let totalCanvasHeight = topPad + staffHeight + stemAreaHeight + 4.0

        let leftLabelWidth: CGFloat = 24.0
        let stepSpacing: CGFloat = max(38.0 * min(textScale, 1.18), 35.0)
        let staffWidth = max(CGFloat(rowSteps.count) * stepSpacing + 34.0, 260.0)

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

                    // 2. Start barline
                    var leftBar = Path()
                    leftBar.move(to: CGPoint(x: staffLeft, y: topPad))
                    leftBar.addLine(to: CGPoint(x: staffLeft, y: topPad + staffHeight))
                    ctx.stroke(leftBar, with: .color(theme.primaryText.opacity(0.6)), lineWidth: 1.8)

                    // 3. Internal measure barlines whenever a new 4-beat bar starts inside this row
                    func stepX(_ localIdx: Int) -> CGFloat {
                        staffLeft + 24.0 + CGFloat(localIdx) * stepSpacing
                    }

                    for localIdx in 1..<rowSteps.count {
                        let prevBar = Int(floor((rowSteps[localIdx - 1].beatPosition + 0.001) / 4.0))
                        let currBar = Int(floor((rowSteps[localIdx].beatPosition + 0.001) / 4.0))
                        if currBar > prevBar {
                            let barX = (stepX(localIdx - 1) + stepX(localIdx)) * 0.5
                            var midBar = Path()
                            midBar.move(to: CGPoint(x: barX, y: topPad))
                            midBar.addLine(to: CGPoint(x: barX, y: topPad + staffHeight))
                            ctx.stroke(midBar, with: .color(theme.primaryText.opacity(0.45)), lineWidth: 1.4)
                        }
                    }

                    // 4. End barline (double barline on final row)
                    var rightBar = Path()
                    rightBar.move(to: CGPoint(x: staffRight, y: topPad))
                    rightBar.addLine(to: CGPoint(x: staffRight, y: topPad + staffHeight))
                    ctx.stroke(rightBar, with: .color(theme.primaryText.opacity(0.65)), lineWidth: isLastRow ? 2.4 : 1.5)

                    // 5. Stems & rhythm beams below staff
                    let stemTopY = topPad + staffHeight + 7.0
                    let stemBottomY = stemTopY + 19.0
                    let stemColor = theme.primaryText.opacity(0.85)

                    for (localIdx, step) in rowSteps.enumerated() {
                        let x = stepX(localIdx)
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
                        if r.beamCount == 0 {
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

                        let startBar = Int(floor((rowSteps[i].beatPosition + 0.001) / 4.0))
                        var j = i + 1
                        while j < rowSteps.count
                                && (j - i) < groupMaxSize
                                && rowSteps[j].rhythm == r
                                && Int(floor((rowSteps[j].beatPosition + 0.001) / 4.0)) == startBar {
                            j += 1
                        }

                        let startX = stepX(i)
                        let endX = stepX(j - 1)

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
                .frame(width: leftLabelWidth + staffWidth + 8, height: totalCanvasHeight)

                // String name labels on left
                ForEach(0..<stringCount, id: \.self) { sIdx in
                    Text(stringNames[sIdx])
                        .font(.system(size: 11 * min(textScale, 1.2), weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.secondaryText)
                        .frame(width: leftLabelWidth - 4, alignment: .trailing)
                        .position(x: (leftLabelWidth - 4) / 2, y: topPad + CGFloat(sIdx) * stringSpacing)
                }

                // Beat markers on top + Fret number pills on strings
                ForEach(Array(rowSteps.enumerated()), id: \.offset) { localIdx, step in
                    let x = leftLabelWidth + 24.0 + CGFloat(localIdx) * stepSpacing

                    if let beatLabel = beatLabelText(for: step.beatPosition, rhythm: step.rhythm) {
                        Text(beatLabel)
                            .font(.system(size: 9.5 * min(textScale, 1.2), weight: beatLabel.first?.isNumber == true ? .bold : .medium, design: .monospaced))
                            .foregroundStyle(beatLabel.first?.isNumber == true ? theme.accentBlue : theme.secondaryText.opacity(0.75))
                            .position(x: x, y: 7)
                    }

                    ForEach(Array(step.notes.enumerated()), id: \.offset) { _, note in
                        let y = topPad + CGFloat(note.stringIndex) * stringSpacing
                        Text("\(note.fret)\(note.suffix)")
                            .font(.system(size: 12 * min(textScale, 1.25), weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.primaryText)
                            .padding(.horizontal, 3)
                            .background(theme.cardBackground)
                            .position(x: x, y: y)
                    }
                }

                // Triplet "3" badges below triplet beam groups
                ForEach(tripletGroupCenters(resolved: rowSteps, leftOffset: leftLabelWidth + 24.0, stepSpacing: stepSpacing), id: \.self) { centerX in
                    Text("3")
                        .font(.system(size: 9.5 * min(textScale, 1.2), weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.accentBlue)
                        .position(x: centerX, y: topPad + staffHeight + 33.0)
                }
            }
            .frame(width: leftLabelWidth + staffWidth + 8, height: totalCanvasHeight)
        }
    }

    private func splitIntoRows(resolved: [ResolvedLickStep], beatsPerRow: Double) -> [[ResolvedLickStep]] {
        guard !resolved.isEmpty else { return [] }
        var rows: [[ResolvedLickStep]] = []
        var current: [ResolvedLickStep] = []
        var currentRowIndex = 0

        for step in resolved {
            let rowIdx = Int(floor((step.beatPosition + 0.001) / beatsPerRow))
            if rowIdx != currentRowIndex && !current.isEmpty {
                rows.append(current)
                current = []
                currentRowIndex = rowIdx
            }
            current.append(step)
        }
        if !current.isEmpty {
            rows.append(current)
        }
        return rows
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

    private func tripletGroupCenters(resolved: [ResolvedLickStep], leftOffset: CGFloat, stepSpacing: CGFloat) -> [CGFloat] {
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
                    let midX = leftOffset + (CGFloat(i) + CGFloat(j - 1)) * 0.5 * stepSpacing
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
