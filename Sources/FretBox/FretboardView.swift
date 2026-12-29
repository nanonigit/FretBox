import FretBoxCore
import SwiftUI

struct FretboardView: View {
    @Bindable var state: AppState
    var expanded: Bool = false
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    @State private var draftStartFret: Int? = nil
    @State private var draftEndFret: Int? = nil
    @State private var resizingBoxID: UUID? = nil
    @State private var resizingEdge: ResizeEdge? = nil

    private enum ResizeEdge {
        case left
        case right
    }

    private let inlayFrets: Set<Int> = [3, 5, 7, 9, 12, 15, 17, 19, 21]
    private let labelColumnWidth: CGFloat = 34

    var body: some View {
        let fretNumberHeight: CGFloat = ceil(16 * textScale)
        let isCompactForPhrase = (state.practiceMode == .phraseTraining)
        let baseHeight: CGFloat = state.settings.instrument == .guitar
            ? (expanded ? 256 : (isCompactForPhrase ? 184 : 210))
            : (expanded ? 196 : (isCompactForPhrase ? 148 : 160))
        let cardHeight: CGFloat = baseHeight + fretNumberHeight

        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let maxFret = state.settings.fretRange.resolvedMaxFret(availableWidth: geo.size.width)
                let fretCount = maxFret + 1
                let boardWidth = max(geo.size.width - labelColumnWidth - 8, 200)
                let cellWidth = boardWidth / CGFloat(fretCount)
                let stringCount = state.settings.instrument.stringCount
                let availableForStrings = max(geo.size.height - fretNumberHeight - 24, CGFloat(stringCount) * 24)
                let rowHeight = min(availableForStrings / CGFloat(stringCount), 38)
                let boardHeight = rowHeight * CGFloat(stringCount)

                VStack(spacing: 4) {
                    HStack(spacing: 0) {
                        // String labels (1弦 ... N弦)
                        VStack(spacing: 0) {
                            ForEach(0..<stringCount, id: \.self) { sIdx in
                                Text("\(sIdx + 1)弦")
                                    .font(.system(size: 11 * textScale, weight: .semibold))
                                    .foregroundStyle(theme.secondaryText)
                                    .frame(width: labelColumnWidth, height: rowHeight)
                            }
                        }

                        // Fretboard canvas + markers + position boxes
                        ZStack(alignment: .topLeading) {
                            // 1. Fret wires, nut, inlays, strings
                            fretboardGrid(
                                stringCount: stringCount,
                                fretCount: fretCount,
                                cellWidth: cellWidth,
                                rowHeight: rowHeight,
                                boardWidth: boardWidth,
                                boardHeight: boardHeight
                            )

                            // 2. Draft drag selection box
                            if let dStart = draftStartFret, let dEnd = draftEndFret {
                                let lo = min(dStart, dEnd)
                                let hi = max(dStart, dEnd)
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.blue.opacity(0.14))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4)
                                            .stroke(Color.blue, style: StrokeStyle(lineWidth: 2, dash: [5, 3]))
                                    )
                                    .frame(width: CGFloat(hi - lo + 1) * cellWidth, height: boardHeight)
                                    .offset(x: CGFloat(lo) * cellWidth, y: 0)
                                    .allowsHitTesting(false)
                            }

                            // 3. Note markers
                            noteMarkersLayer(
                                stringCount: stringCount,
                                fretCount: fretCount,
                                cellWidth: cellWidth,
                                rowHeight: rowHeight
                            )
                            .allowsHitTesting(false)

                            // 3.5. Live lick preview active note pulse rings
                            if state.isPreviewingLick && !state.activeLickNotes.isEmpty {
                                let pulseSize = min(min(cellWidth * 0.92, rowHeight * 0.92), 34.0)
                                ForEach(Array(state.activeLickNotes.enumerated()), id: \.offset) { _, pos in
                                    if pos.stringIndex >= 0 && pos.stringIndex < stringCount && pos.fret >= 0 && pos.fret <= maxFret {
                                        Circle()
                                            .fill(Color.orange.opacity(0.28))
                                            .overlay(
                                                Circle()
                                                    .stroke(Color.orange, lineWidth: 2.8)
                                            )
                                            .shadow(color: Color.orange.opacity(0.85), radius: 6)
                                            .frame(width: pulseSize, height: pulseSize)
                                            .position(
                                                x: (CGFloat(pos.fret) + 0.5) * cellWidth,
                                                y: (CGFloat(pos.stringIndex) + 0.5) * rowHeight
                                            )
                                            .transition(.scale(scale: 0.75).combined(with: .opacity))
                                    }
                                }
                                .allowsHitTesting(false)
                                .animation(.easeOut(duration: 0.08), value: state.activeLickStepIndex)
                            }

                            // 4. Existing interactive PositionBoxes (numbered ①②③... by startFret)
                            let hasBoxSelection = (state.boxSelectionMode != .allPositions)
                            ForEach(Array(state.orderedPositionBoxes.enumerated()), id: \.element.id) { idx, box in
                                if box.startFret <= maxFret {
                                    positionBoxOverlay(
                                        box: box,
                                        numberLabel: PositionBox.circledNumber(for: idx),
                                        isSelected: state.isBoxHighlighted(box.id),
                                        isDimmed: hasBoxSelection && !state.isBoxHighlighted(box.id),
                                        maxFret: maxFret,
                                        cellWidth: cellWidth,
                                        boardHeight: boardHeight
                                    )
                                }
                            }
                        }
                        .frame(width: boardWidth, height: boardHeight)
                        .coordinateSpace(name: "fretboardSpace")
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 6, coordinateSpace: .local)
                                .onChanged { value in
                                    guard resizingBoxID == nil else { return }
                                    let startF = fretIndex(atX: value.startLocation.x, cellWidth: cellWidth, maxFret: maxFret)
                                    let currF = fretIndex(atX: value.location.x, cellWidth: cellWidth, maxFret: maxFret)
                                    draftStartFret = startF
                                    draftEndFret = currF
                                }
                                .onEnded { value in
                                    guard resizingBoxID == nil else { return }
                                    let startF = fretIndex(atX: value.startLocation.x, cellWidth: cellWidth, maxFret: maxFret)
                                    let endF = fretIndex(atX: value.location.x, cellWidth: cellWidth, maxFret: maxFret)
                                    draftStartFret = nil
                                    draftEndFret = nil
                                    state.addPositionBox(startFret: startF, endFret: endF)
                                }
                        )
                    }

                    // Fret numbers row
                    HStack(spacing: 0) {
                        Spacer().frame(width: labelColumnWidth)
                        ForEach(0..<fretCount, id: \.self) { fret in
                            Text("\(fret)")
                                .font(.system(size: 11 * textScale, weight: inlayFrets.contains(fret) ? .bold : .medium))
                                .foregroundStyle(inlayFrets.contains(fret) ? theme.primaryText : theme.secondaryText)
                                .frame(width: cellWidth, height: fretNumberHeight)
                        }
                    }
                }
                .padding(.vertical, 6)
                .padding(.trailing, 8)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
            }
            .frame(height: cardHeight)

            Divider()
                .opacity(0.65)

            HStack(spacing: 8) {
                Text("囲みの ● を動かして幅を調整、指板をドラッグして新しい囲みを作れます（最大6個）。")
                    .font(.system(size: 11 * textScale))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 6)

                // Quick Fretboard Label Mode (度数 / 音名)
                HStack(spacing: 2) {
                    ForEach(MarkerLabelMode.allCases) { mode in
                        let selected = state.settings.labelMode == mode
                        Button {
                            state.settings.labelMode = mode
                        } label: {
                            Text(mode.displayName)
                                .font(.system(size: 10.5 * textScale, weight: selected ? .bold : .medium))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 4)
                                                .stroke(selected ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                                        )
                                )
                                .foregroundStyle(selected ? theme.controlSelectedForeground : theme.primaryText)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .help("指板上の表記を「度数（R, ♭3, 5…）」と「音名（E, G, B…）」で切替")

                // Memorization Mode (hide non-roots right alongside the fretboard it affects)
                let hideOn = state.settings.hideNonRoots
                Button {
                    state.settings.hideNonRoots.toggle()
                } label: {
                    HStack(spacing: 3.5) {
                        Image(systemName: hideOn ? "eye.slash.fill" : "eye")
                            .font(.system(size: 10 * textScale, weight: .semibold))
                        Text(hideOn ? "暗記: Rのみ" : "暗記モード")
                            .font(.system(size: 10.5 * textScale, weight: .semibold))
                    }
                    .foregroundStyle(hideOn ? Color.white : theme.secondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(hideOn ? Color.orange : theme.controlBackground)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(hideOn ? Color.orange : theme.controlBorder, lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(.plain)
                .help("指板上のルート以外の音を隠してスケール暗記練習")
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private func fretboardGrid(
        stringCount: Int,
        fretCount: Int,
        cellWidth: CGFloat,
        rowHeight: CGFloat,
        boardWidth: CGFloat,
        boardHeight: CGFloat
    ) -> some View {
        Canvas { context, _ in
            // Inlay dots
            for fret in 1..<fretCount where inlayFrets.contains(fret) {
                let cx = (CGFloat(fret) + 0.5) * cellWidth
                let dotColor = theme.inlayDot
                if fret == 12 {
                    let y1 = boardHeight * 0.30
                    let y2 = boardHeight * 0.70
                    context.fill(Path(ellipseIn: CGRect(x: cx - 5, y: y1 - 5, width: 10, height: 10)), with: .color(dotColor))
                    context.fill(Path(ellipseIn: CGRect(x: cx - 5, y: y2 - 5, width: 10, height: 10)), with: .color(dotColor))
                } else {
                    let cy = boardHeight * 0.5
                    context.fill(Path(ellipseIn: CGRect(x: cx - 5, y: cy - 5, width: 10, height: 10)), with: .color(dotColor))
                }
            }

            // Fret wires (vertical lines)
            for fret in 1...fretCount {
                let x = CGFloat(fret) * cellWidth
                var path = Path()
                path.move(to: CGPoint(x: x, y: rowHeight * 0.5))
                path.addLine(to: CGPoint(x: x, y: boardHeight - rowHeight * 0.5))
                if fret == 1 {
                    // Nut
                    context.stroke(path, with: .color(theme.nutColor), lineWidth: 3.5)
                } else {
                    context.stroke(path, with: .color(theme.fretWireColor), lineWidth: 1.0)
                }
            }

            // Strings (horizontal lines)
            for sIdx in 0..<stringCount {
                let y = (CGFloat(sIdx) + 0.5) * rowHeight
                var path = Path()
                path.move(to: CGPoint(x: cellWidth * 0.5, y: y))
                path.addLine(to: CGPoint(x: boardWidth, y: y))
                let thickness = 1.0 + CGFloat(sIdx) * 0.28
                context.stroke(path, with: .color(theme.stringColor), lineWidth: thickness)
            }
        }
    }

    @ViewBuilder
    private func noteMarkersLayer(
        stringCount: Int,
        fretCount: Int,
        cellWidth: CGFloat,
        rowHeight: CGFloat
    ) -> some View {
        let ctx = state.activeContext
        let activeBoxes = state.activeConstraintBoxes
        let allBoxes = state.settings.positionBoxes
        let boxesToHighlight = activeBoxes.isEmpty ? allBoxes : activeBoxes
        let hasBoxes = !boxesToHighlight.isEmpty
        let badgeSize = min(min(cellWidth * 0.78, rowHeight * 0.78), 28.0)

        let isMemoryBlank = (state.practiceMode == .memoryTraining && !state.memoryRevealAnswer && state.memoryHintLevel == .blank)
        let nextTargetPC: PitchClass? = (state.practiceMode == .chordChanges && state.bars.count > 1 && !isMemoryBlank)
            ? state.nextChordTargetPreview.targetPitch
            : nil

        ForEach(0..<stringCount, id: \.self) { sIdx in
            ForEach(0..<fretCount, id: \.self) { fret in
                let pc = state.settings.instrument.pitchClass(stringIndex: sIdx, fret: fret)
                let isInsideBox = !hasBoxes || boxesToHighlight.contains(where: { $0.contains(fret: fret) })
                let outOfBoxOpacity: Double = (state.practiceMode == .positionTraining && hasBoxes && !isInsideBox) ? 0.18 : 1.0

                // Gold target ring preview in Chord Changes mode (Wave B05 / Wave C foundation)
                if let targetPC = nextTargetPC, pc == targetPC {
                    Circle()
                        .stroke(theme.targetGold, lineWidth: 2.2)
                        .frame(width: badgeSize + 6, height: badgeSize + 6)
                        .opacity(isInsideBox ? 0.95 : 0.35)
                        .position(
                            x: (CGFloat(fret) + 0.5) * cellWidth,
                            y: (CGFloat(sIdx) + 0.5) * rowHeight
                        )
                }

                if let marker = resolvedModeMarker(for: pc, context: ctx) {
                    noteBadge(marker: marker, size: badgeSize, emphasized: isInsideBox)
                        .opacity(outOfBoxOpacity)
                        .position(
                            x: (CGFloat(fret) + 0.5) * cellWidth,
                            y: (CGFloat(sIdx) + 0.5) * rowHeight
                        )
                }
            }
        }
    }

    private func resolvedModeMarker(for pc: PitchClass, context ctx: ActiveScaleContext) -> FretCellMarker? {
        switch state.practiceMode {
        case .memoryTraining:
            if state.memoryRevealAnswer {
                return FretboardCalculator.marker(
                    for: pc,
                    context: ctx,
                    displayMode: .both,
                    labelMode: state.settings.labelMode,
                    hideNonRoots: false
                )
            }
            switch state.memoryHintLevel {
            case .blank:
                return nil
            case .rootsOnly:
                return FretboardCalculator.marker(
                    for: pc,
                    context: ctx,
                    displayMode: state.settings.displayMode,
                    labelMode: state.settings.labelMode,
                    hideNonRoots: true
                )
            case .guideTones:
                let iv = state.activeBar.root.interval(to: pc)
                guard ChordToneDegreeFilter.guideTones.matches(intervalFromChordRoot: iv, quality: state.activeBar.quality) else {
                    return nil
                }
                return FretboardCalculator.marker(
                    for: pc,
                    context: ctx,
                    displayMode: .chordTonesOnly,
                    labelMode: state.settings.labelMode,
                    hideNonRoots: false
                )
            case .chordTones:
                return FretboardCalculator.marker(
                    for: pc,
                    context: ctx,
                    displayMode: .chordTonesOnly,
                    labelMode: state.settings.labelMode,
                    hideNonRoots: false
                )
            case .allScale:
                return FretboardCalculator.marker(
                    for: pc,
                    context: ctx,
                    displayMode: .both,
                    labelMode: state.settings.labelMode,
                    hideNonRoots: false
                )
            }

        case .chordTone:
            let iv = state.activeBar.root.interval(to: pc)
            if state.chordToneFilter != .all {
                guard state.chordToneFilter.matches(intervalFromChordRoot: iv, quality: state.activeBar.quality) else {
                    return nil
                }
                return FretboardCalculator.marker(
                    for: pc,
                    context: ctx,
                    displayMode: .chordTonesOnly,
                    labelMode: state.settings.labelMode,
                    hideNonRoots: false
                )
            }
            return FretboardCalculator.marker(
                for: pc,
                context: ctx,
                displayMode: .both,
                labelMode: state.settings.labelMode,
                hideNonRoots: false
            )

        default:
            return FretboardCalculator.marker(
                for: pc,
                context: ctx,
                displayMode: state.settings.displayMode,
                labelMode: state.settings.labelMode,
                hideNonRoots: state.settings.hideNonRoots
            )
        }
    }

    @ViewBuilder
    private func noteBadge(marker: FretCellMarker, size: CGFloat, emphasized: Bool) -> some View {
        let fontSize = min(max(size * 0.44 * textScale, 10), size * 0.62)
        Group {
            if marker.isRoot {
                RoundedRectangle(cornerRadius: 4)
                    .fill(emphasized ? theme.rootFillActive : theme.rootFillDimmed)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(marker.inChordTones ? Color(red: 0.96, green: 0.74, blue: 0.18) : Color.clear, lineWidth: 2)
                    )
                    .overlay(
                        Text(marker.label)
                            .font(.system(size: fontSize, weight: .bold))
                            .foregroundStyle(emphasized ? theme.rootTextActive : theme.rootTextDimmed)
                    )
            } else if marker.inChordTones {
                Circle()
                    .fill(emphasized ? theme.chordFillActive : theme.chordFillDimmed)
                    .overlay(
                        Circle()
                            .stroke(emphasized ? Color.black.opacity(0.75) : theme.chordStrokeDimmed, lineWidth: emphasized ? 1.6 : 1.2)
                    )
                    .overlay(
                        Text(marker.label)
                            .font(.system(size: fontSize, weight: emphasized ? .bold : .semibold))
                            .foregroundStyle(emphasized ? Color.black : theme.chordTextDimmed)
                    )
            } else if marker.inPrimaryScale {
                Circle()
                    .fill(emphasized ? theme.scaleFillActive : theme.scaleFillDimmed)
                    .overlay(
                        Circle()
                            .stroke(emphasized ? theme.scaleStrokeActive : theme.scaleStrokeDimmed, lineWidth: emphasized ? 1.6 : 1.2)
                    )
                    .overlay(
                        Text(marker.label)
                            .font(.system(size: fontSize, weight: emphasized ? .semibold : .medium))
                            .foregroundStyle(emphasized ? theme.scaleTextActive : theme.scaleTextDimmed)
                    )
            } else {
                // Secondary overlaid scale note
                Circle()
                    .fill(emphasized ? theme.overlayFillActive : theme.overlayFillDimmed)
                    .overlay(
                        Circle()
                            .stroke(
                                emphasized ? theme.overlayStrokeActive : theme.overlayStrokeDimmed,
                                style: StrokeStyle(lineWidth: emphasized ? 1.5 : 1.2, dash: [3, 2])
                            )
                    )
                    .overlay(
                        Text(marker.label)
                            .font(.system(size: fontSize, weight: emphasized ? .semibold : .medium))
                            .foregroundStyle(emphasized ? theme.overlayTextActive : theme.overlayTextDimmed)
                    )
            }
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private func positionBoxOverlay(
        box: PositionBox,
        numberLabel: String,
        isSelected: Bool,
        isDimmed: Bool,
        maxFret: Int,
        cellWidth: CGFloat,
        boardHeight: CGFloat
    ) -> some View {
        let clampedEnd = min(box.endFret, maxFret)
        let xStart = CGFloat(box.startFret) * cellWidth
        let width = max(CGFloat(clampedEnd - box.startFret + 1) * cellWidth, cellWidth)
        let strokeColor = isSelected
            ? Color(red: 0.14, green: 0.72, blue: 1.0)
            : Color(red: 0.14, green: 0.42, blue: 0.86).opacity(isDimmed ? 0.48 : 1.0)

        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 4)
                .fill(isSelected
                      ? Color(red: 0.14, green: 0.72, blue: 1.0).opacity(0.13)
                      : Color.blue.opacity(isDimmed ? 0.02 : 0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(strokeColor, lineWidth: isSelected ? 3.0 : (isDimmed ? 1.5 : 2.2))
                )
                .shadow(color: isSelected ? Color(red: 0.14, green: 0.72, blue: 1.0).opacity(0.45) : .clear, radius: isSelected ? 6 : 0)
                .allowsHitTesting(false)

            // Numbered selection badge (① ② ③ ...) at top-left
            Button {
                state.toggleSelectedBox(id: box.id)
            } label: {
                Text(numberLabel)
                    .font(.system(size: 11 * textScale, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4.5)
                    .frame(height: 18)
                    .background(strokeColor, in: RoundedRectangle(cornerRadius: 4))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(isSelected ? Color.white.opacity(0.9) : Color.clear, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .offset(x: -2, y: -10)
            .help(isSelected
                  ? "\(numberLabel) \(box.startFret)〜\(box.endFret)F の絞り込みを解除"
                  : "\(numberLabel) \(box.startFret)〜\(box.endFret)F の中で弾ける運指に自動リポジション")

            // Delete (×) button
            Button {
                state.removePositionBox(id: box.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9 * textScale, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 17, height: 17)
                    .background(strokeColor, in: RoundedRectangle(cornerRadius: 3))
            }
            .buttonStyle(.plain)
            .offset(x: 2, y: -9)
            .help("\(box.startFret)〜\(box.endFret)フレットの囲みを消す")

            // Left resize handle
            Circle()
                .fill(strokeColor)
                .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                .frame(width: 12, height: 12)
                .position(x: 0, y: boardHeight / 2)
                .gesture(
                    DragGesture(coordinateSpace: .named("fretboardSpace"))
                        .onChanged { value in
                            resizingBoxID = box.id
                            resizingEdge = .left
                            let targetFret = fretIndex(atX: value.location.x, cellWidth: cellWidth, maxFret: maxFret)
                            let newStart = min(targetFret, box.endFret)
                            if newStart != box.startFret {
                                state.updatePositionBox(PositionBox(id: box.id, startFret: newStart, endFret: box.endFret))
                            }
                        }
                        .onEnded { _ in
                            resizingBoxID = nil
                            resizingEdge = nil
                        }
                )

            // Right resize handle
            Circle()
                .fill(Color(red: 0.14, green: 0.42, blue: 0.86))
                .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                .frame(width: 12, height: 12)
                .position(x: width, y: boardHeight / 2)
                .gesture(
                    DragGesture(coordinateSpace: .named("fretboardSpace"))
                        .onChanged { value in
                            resizingBoxID = box.id
                            resizingEdge = .right
                            let targetFret = fretIndex(atX: value.location.x, cellWidth: cellWidth, maxFret: maxFret)
                            let newEnd = max(targetFret, box.startFret)
                            if newEnd != box.endFret {
                                state.updatePositionBox(PositionBox(id: box.id, startFret: box.startFret, endFret: newEnd))
                            }
                        }
                        .onEnded { _ in
                            resizingBoxID = nil
                            resizingEdge = nil
                        }
                )
        }
        .frame(width: width, height: boardHeight)
        .offset(x: xStart, y: 0)
    }

    private func fretIndex(atX x: CGFloat, cellWidth: CGFloat, maxFret: Int) -> Int {
        let raw = Int(floor(x / max(cellWidth, 1)))
        return min(max(raw, 0), maxFret)
    }
}
