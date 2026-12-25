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
        let stringCount = stringNames.count
        let stringSpacing: CGFloat = 15.0 * min(textScale, 1.2)
        let topPad: CGFloat = 18.0
        let staffHeight = CGFloat(stringCount - 1) * stringSpacing
        let stemAreaHeight: CGFloat = 38.0
        let totalCanvasHeight = topPad + staffHeight + stemAreaHeight + 6.0

        let leftLabelWidth: CGFloat = 24.0
        let stepSpacing: CGFloat = max(40.0 * min(textScale, 1.2), 38.0)
        let staffWidth = max(CGFloat(resolved.count) * stepSpacing + 34.0, 260.0)

        VStack(alignment: .leading, spacing: 6) {
            // Header row: Title + Groove badge + Preview button
            HStack(spacing: 8) {
                Text("TAB: \(item.lickTitle)")
                    .font(.system(size: 12 * min(textScale, 1.25), weight: .bold))
                    .foregroundStyle(theme.primaryText)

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

            // Vector TAB Staff + Musical Rhythm Stems & Beams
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

                        // 2. Start & end barlines
                        var leftBar = Path()
                        leftBar.move(to: CGPoint(x: staffLeft, y: topPad))
                        leftBar.addLine(to: CGPoint(x: staffLeft, y: topPad + staffHeight))
                        ctx.stroke(leftBar, with: .color(theme.primaryText.opacity(0.6)), lineWidth: 1.8)

                        var rightBar = Path()
                        rightBar.move(to: CGPoint(x: staffRight, y: topPad))
                        rightBar.addLine(to: CGPoint(x: staffRight, y: topPad + staffHeight))
                        ctx.stroke(rightBar, with: .color(theme.primaryText.opacity(0.6)), lineWidth: 2.2)

                        // 3. Stems & rhythm beams below staff
                        let stemTopY = topPad + staffHeight + 7.0
                        let stemBottomY = stemTopY + 20.0
                        let stemColor = theme.primaryText.opacity(0.85)

                        func stepX(_ idx: Int) -> CGFloat {
                            staffLeft + 24.0 + CGFloat(idx) * stepSpacing
                        }

                        // Draw vertical stems (shorter open stem for half note)
                        for (idx, step) in resolved.enumerated() {
                            let x = stepX(idx)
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

                        // Group consecutive beamed notes by beat / triplet group
                        var i = 0
                        while i < resolved.count {
                            let r = resolved[i].rhythm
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

                            var j = i + 1
                            while j < resolved.count && (j - i) < groupMaxSize && resolved[j].rhythm == r {
                                j += 1
                            }

                            let startX = stepX(i)
                            let endX = stepX(j - 1)

                            if j - i >= 2 {
                                // Primary beam
                                var beam1 = Path()
                                beam1.move(to: CGPoint(x: startX - 0.5, y: stemBottomY))
                                beam1.addLine(to: CGPoint(x: endX + 0.5, y: stemBottomY))
                                ctx.stroke(beam1, with: .color(stemColor), lineWidth: 3.0)

                                // Secondary beam for 16th notes
                                if r.beamCount >= 2 {
                                    var beam2 = Path()
                                    beam2.move(to: CGPoint(x: startX - 0.5, y: stemBottomY - 5.0))
                                    beam2.addLine(to: CGPoint(x: endX + 0.5, y: stemBottomY - 5.0))
                                    ctx.stroke(beam2, with: .color(stemColor), lineWidth: 2.5)
                                }
                            } else {
                                // Single flag for lone 8th / 16th note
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
                    ForEach(resolved) { step in
                        let x = leftLabelWidth + 24.0 + CGFloat(step.id) * stepSpacing

                        // Beat label above staff on downbeats & offbeats
                        if let beatLabel = beatLabelText(for: step.beatPosition, rhythm: step.rhythm) {
                            Text(beatLabel)
                                .font(.system(size: 9.5 * min(textScale, 1.2), weight: beatLabel.first?.isNumber == true ? .bold : .medium, design: .monospaced))
                                .foregroundStyle(beatLabel.first?.isNumber == true ? theme.accentBlue : theme.secondaryText.opacity(0.75))
                                .position(x: x, y: 7)
                        }

                        // Fret tokens with opaque card-colored backing so lines never cut through numbers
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
                    ForEach(tripletGroupCenters(resolved: resolved, leftOffset: leftLabelWidth + 24.0, stepSpacing: stepSpacing), id: \.self) { centerX in
                        Text("3")
                            .font(.system(size: 9.5 * min(textScale, 1.2), weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.accentBlue)
                            .position(x: centerX, y: topPad + staffHeight + 35.0)
                    }
                }
                .frame(width: leftLabelWidth + staffWidth + 8, height: totalCanvasHeight)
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
                var j = i + 1
                while j < resolved.count && (j - i) < 3 && resolved[j].rhythm == .triplet {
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
