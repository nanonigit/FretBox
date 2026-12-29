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
        let fretNumberHeight: CGFloat = ceil(18 * textScale)
        let isCompactForPhrase = (state.practiceMode == .phraseTraining) || (state.practiceMode == .freeImprov && state.freeImprovShowTab)
        let baseHeight: CGFloat = state.settings.instrument == .guitar
            ? (expanded ? 280 : (isCompactForPhrase ? 182 : 210))
            : (expanded ? 220 : (isCompactForPhrase ? 148 : 160))

        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let zoomBox = state.positionZoomEnabled ? (state.activeConstraintBoxes.first ?? state.orderedPositionBoxes.first) : nil
                let fullMaxFret = state.settings.fretRange.resolvedMaxFret(availableWidth: geo.size.width)
                let startFret = zoomBox.map { max(0, $0.startFret - 1) } ?? 0
                let endFret = zoomBox.map { min(22, $0.endFret + 1) } ?? fullMaxFret
                let fretCount = max(endFret - startFret + 1, 1)
                let boardWidth = max(geo.size.width - labelColumnWidth - 8, 200)
                let cellWidth = boardWidth / CGFloat(fretCount)
                let stringCount = state.settings.instrument.stringCount
                let availableForStrings = max(geo.size.height - fretNumberHeight - 16, CGFloat(stringCount) * 24)
                let maxRowH: CGFloat = expanded ? 58 : 38
                let rowHeight = min(availableForStrings / CGFloat(stringCount), maxRowH)
                let boardHeight = rowHeight * CGFloat(stringCount)

                VStack(spacing: 4) {
                    HStack(spacing: 0) {
                        // String labels (1弦 ... N弦)
                        VStack(spacing: 0) {
                            ForEach(0..<stringCount, id: \.self) { sIdx in
                                Text("\(sIdx + 1)弦")
                                    .font(.system(size: (expanded ? 12.5 : 11) * textScale, weight: .semibold))
                                    .foregroundStyle(theme.secondaryText)
                                    .frame(width: labelColumnWidth, height: rowHeight)
                            }
                        }

                        // Fretboard canvas + markers + position boxes
                        ZStack(alignment: .topLeading) {
                            // 1. Fret wires, nut, inlays, strings
                            fretboardGrid(
                                stringCount: stringCount,
                                startFret: startFret,
                                fretCount: fretCount,
                                cellWidth: cellWidth,
                                rowHeight: rowHeight,
                                boardWidth: boardWidth,
                                boardHeight: boardHeight
                            )

                            // 2. Draft drag selection box
                            if let dStart = draftStartFret, let dEnd = draftEndFret {
                                let lo = max(startFret, min(dStart, dEnd))
                                let hi = min(endFret, max(dStart, dEnd))
                                if hi >= lo {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.blue.opacity(0.14))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 4)
                                                .stroke(Color.blue, style: StrokeStyle(lineWidth: 2, dash: [5, 3]))
                                        )
                                        .frame(width: CGFloat(hi - lo + 1) * cellWidth, height: boardHeight)
                                        .offset(x: CGFloat(lo - startFret) * cellWidth, y: 0)
                                        .allowsHitTesting(false)
                                }
                            }

                            // 3. Note markers
                            noteMarkersLayer(
                                stringCount: stringCount,
                                startFret: startFret,
                                fretCount: fretCount,
                                cellWidth: cellWidth,
                                rowHeight: rowHeight
                            )
                            .allowsHitTesting(false)

                            // 3.2. Voice Leading Path Overlay (Wave C07)
                            if state.practiceMode == .chordChanges && state.shouldShowTargetCueNow && state.pathDisplayMode != .hidden && state.pathDisplayMode != .targetOnly {
                                voiceLeadingPathOverlay(
                                    startFret: startFret,
                                    endFret: endFret,
                                    stringCount: stringCount,
                                    cellWidth: cellWidth,
                                    rowHeight: rowHeight
                                )
                                .allowsHitTesting(false)
                            }

                            // 3.5. Live lick preview active note pulse rings
                            if state.isPreviewingLick && !state.activeLickNotes.isEmpty {
                                let pulseSize = min(min(cellWidth * 0.92, rowHeight * 0.92), expanded ? 40.0 : 34.0)
                                ForEach(Array(state.activeLickNotes.enumerated()), id: \.offset) { _, pos in
                                    if pos.stringIndex >= 0 && pos.stringIndex < stringCount && pos.fret >= startFret && pos.fret <= endFret {
                                        Circle()
                                            .fill(Color.orange.opacity(0.28))
                                            .overlay(
                                                Circle()
                                                    .stroke(Color.orange, lineWidth: 2.8)
                                            )
                                            .shadow(color: Color.orange.opacity(0.85), radius: 6)
                                            .frame(width: pulseSize, height: pulseSize)
                                            .position(
                                                x: (CGFloat(pos.fret - startFret) + 0.5) * cellWidth,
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
                                if box.endFret >= startFret && box.startFret <= endFret {
                                    positionBoxOverlay(
                                        box: box,
                                        numberLabel: PositionBox.circledNumber(for: idx),
                                        isSelected: state.isBoxHighlighted(box.id),
                                        isDimmed: hasBoxSelection && !state.isBoxHighlighted(box.id),
                                        startFret: startFret,
                                        maxFret: endFret,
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
                            SpatialTapGesture()
                                .onEnded { value in
                                    guard state.practiceMode == .chordChanges else { return }
                                    let sIdx = max(0, min(stringCount - 1, Int(value.location.y / rowHeight)))
                                    let f = startFret + fretIndex(atX: value.location.x, cellWidth: cellWidth, maxFret: fretCount - 1)
                                    state.toggleUserReferencePosition(stringIndex: sIdx, fret: f)
                                }
                        )
                        .gesture(
                            DragGesture(minimumDistance: 8, coordinateSpace: .local)
                                .onChanged { value in
                                    guard resizingBoxID == nil else { return }
                                    let startF = startFret + fretIndex(atX: value.startLocation.x, cellWidth: cellWidth, maxFret: fretCount - 1)
                                    let currF = startFret + fretIndex(atX: value.location.x, cellWidth: cellWidth, maxFret: fretCount - 1)
                                    draftStartFret = startF
                                    draftEndFret = currF
                                }
                                .onEnded { value in
                                    guard resizingBoxID == nil else { return }
                                    let startF = startFret + fretIndex(atX: value.startLocation.x, cellWidth: cellWidth, maxFret: fretCount - 1)
                                    let endF = startFret + fretIndex(atX: value.location.x, cellWidth: cellWidth, maxFret: fretCount - 1)
                                    draftStartFret = nil
                                    draftEndFret = nil
                                    state.addPositionBox(startFret: startF, endFret: endF)
                                }
                        )
                    }

                    // Fret numbers row
                    HStack(spacing: 0) {
                        Spacer().frame(width: labelColumnWidth)
                        ForEach(startFret...endFret, id: \.self) { fret in
                            Text("\(fret)")
                                .font(.system(size: (expanded ? 12.5 : 11) * textScale, weight: inlayFrets.contains(fret) ? .bold : .medium))
                                .foregroundStyle(inlayFrets.contains(fret) ? theme.primaryText : theme.secondaryText)
                                .frame(width: cellWidth, height: fretNumberHeight)
                        }
                    }
                }
                .padding(.vertical, 4)
                .padding(.trailing, 8)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
            }
            .frame(minHeight: baseHeight + fretNumberHeight, maxHeight: expanded ? .infinity : baseHeight + fretNumberHeight)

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

                // Position Zoom toggle (B10: enlarge selected position box while keeping full 22F available)
                if !state.orderedPositionBoxes.isEmpty {
                    let zoomOn = state.positionZoomEnabled
                    Button {
                        withAnimation(.easeInOut(duration: DS.Duration.fast)) {
                            state.positionZoomEnabled.toggle()
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: zoomOn ? "minus.magnifyingglass" : "plus.magnifyingglass")
                                .font(.system(size: 10 * textScale, weight: .semibold))
                            Text(zoomOn ? "全22Fへ戻す" : "囲みを拡大")
                                .font(.system(size: 10.5 * textScale, weight: zoomOn ? .bold : .medium))
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(zoomOn ? theme.controlSelectedBackground : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(zoomOn ? theme.accentMint : theme.controlBorder, lineWidth: 1)
                                )
                        )
                        .foregroundStyle(zoomOn ? theme.controlSelectedForeground : theme.primaryText)
                    }
                    .buttonStyle(.plain)
                    .help("選択中のポジション囲みを拡大表示（全22Fへいつでも復帰可能）")
                }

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
        startFret: Int,
        fretCount: Int,
        cellWidth: CGFloat,
        rowHeight: CGFloat,
        boardWidth: CGFloat,
        boardHeight: CGFloat
    ) -> some View {
        Canvas { context, _ in
            // Inlay dots
            for offset in 0..<fretCount {
                let fret = startFret + offset
                guard inlayFrets.contains(fret) else { continue }
                let cx = (CGFloat(offset) + 0.5) * cellWidth
                let dotColor = theme.inlayDot
                let r: CGFloat = expanded ? 6.0 : 5.0
                if fret == 12 {
                    let y1 = boardHeight * 0.30
                    let y2 = boardHeight * 0.70
                    context.fill(Path(ellipseIn: CGRect(x: cx - r, y: y1 - r, width: r * 2, height: r * 2)), with: .color(dotColor))
                    context.fill(Path(ellipseIn: CGRect(x: cx - r, y: y2 - r, width: r * 2, height: r * 2)), with: .color(dotColor))
                } else {
                    let cy = boardHeight * 0.5
                    context.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(dotColor))
                }
            }

            // Fret wires (vertical lines)
            for offset in 1...fretCount {
                let actualFretAfterWire = startFret + offset
                let x = CGFloat(offset) * cellWidth
                var path = Path()
                path.move(to: CGPoint(x: x, y: rowHeight * 0.5))
                path.addLine(to: CGPoint(x: x, y: boardHeight - rowHeight * 0.5))
                if actualFretAfterWire == 1 {
                    context.stroke(path, with: .color(theme.nutColor), lineWidth: 3.5)
                } else {
                    context.stroke(path, with: .color(theme.fretWireColor), lineWidth: 1.0)
                }
            }

            // Strings (horizontal lines)
            for sIdx in 0..<stringCount {
                let y = (CGFloat(sIdx) + 0.5) * rowHeight
                var path = Path()
                path.move(to: CGPoint(x: startFret == 0 ? cellWidth * 0.5 : 0, y: y))
                path.addLine(to: CGPoint(x: boardWidth, y: y))
                let thickness = 1.0 + CGFloat(sIdx) * 0.28
                context.stroke(path, with: .color(theme.stringColor), lineWidth: thickness)
            }
        }
    }

    @ViewBuilder
    private func noteMarkersLayer(
        stringCount: Int,
        startFret: Int,
        fretCount: Int,
        cellWidth: CGFloat,
        rowHeight: CGFloat
    ) -> some View {
        let ctx = state.activeContext
        let activeBoxes = state.activeConstraintBoxes
        let allBoxes = state.settings.positionBoxes
        let boxesToHighlight = activeBoxes.isEmpty ? allBoxes : activeBoxes
        let hasBoxes = !boxesToHighlight.isEmpty
        let badgeSize = min(min(cellWidth * 0.80, rowHeight * 0.80), expanded ? 36.0 : 30.0)

        let isMemoryBlank = (state.practiceMode == .memoryTraining && !state.memoryRevealAnswer && state.memoryHintLevel == .blank)
        let showTargetOverlay = (state.practiceMode == .chordChanges && state.bars.count > 1 && state.shouldShowTargetCueNow && state.pathDisplayMode != .hidden && !isMemoryBlank)
        let isGuideToneTab = (state.chordChangesSubTab == 1)
        let guideTrans = (showTargetOverlay && isGuideToneTab) ? state.activeGuideToneTransition : nil
        let resolution = (showTargetOverlay && !isGuideToneTab) ? state.currentTargetResolution : nil

        let primaryTargetPos: FretPosition? = guideTrans?.to.position ?? resolution?.primaryCandidate?.targetPosition
        let secondaryTargetPositions: Set<FretPosition> = {
            guard showTargetOverlay && !isGuideToneTab && state.pathDisplayMode == .multipleCandidates, let res = resolution else { return [] }
            return Set(res.candidates.dropFirst().prefix(3).map(\.targetPosition))
        }()
        let targetPCs: Set<PitchClass> = {
            if let gt = guideTrans { return [gt.to.tone.pitchClass] }
            return Set(resolution?.targetTones.map(\.pitchClass) ?? [])
        }()
        let commonPCs: Set<PitchClass> = showTargetOverlay
            ? Set(state.currentChordComparison.commonTones.map(\.pitchClass))
            : []
        let refPos: FretPosition? = guideTrans?.from.position ?? resolution?.referencePosition

        ForEach(0..<stringCount, id: \.self) { sIdx in
            ForEach(0..<fretCount, id: \.self) { offset in
                let fret = startFret + offset
                let pc = state.settings.instrument.pitchClass(stringIndex: sIdx, fret: fret)
                let isInsideBox = !hasBoxes || boxesToHighlight.contains(where: { $0.contains(fret: fret) })
                let outOfBoxOpacity: Double = (state.practiceMode == .positionTraining && hasBoxes && !isInsideBox) ? 0.18 : 1.0
                let cx = (CGFloat(offset) + 0.5) * cellWidth
                let cy = (CGFloat(sIdx) + 0.5) * rowHeight
                let thisPos = FretPosition(stringIndex: sIdx, fret: fret, instrument: state.settings.instrument)
                let constraintEval = state.activeConstraints.isEmpty ? nil : state.constraintEvaluation
                let allowedByConstraint = constraintEval.map { $0.allowedPositions.contains(thisPos) } ?? true
                let effectiveOpacity = allowedByConstraint ? outOfBoxOpacity : 0.12

                // Wave C13: Strict visual hierarchy separating Primary Target / Secondary Candidates / Same-PC Other Positions
                if showTargetOverlay {
                    if primaryTargetPos == thisPos {
                        // #1 Primary Recommended Target: Bright Gold double ring
                        ZStack {
                            Circle()
                                .stroke(theme.targetGold, lineWidth: 2.8)
                                .frame(width: badgeSize + 10, height: badgeSize + 10)
                            Circle()
                                .stroke(theme.targetGold.opacity(0.92), lineWidth: 1.4)
                                .frame(width: badgeSize + 4, height: badgeSize + 4)
                        }
                        .shadow(color: theme.targetGold.opacity(0.45), radius: 4)
                        .position(x: cx, y: cy)
                    } else if secondaryTargetPositions.contains(thisPos) {
                        // #2 Secondary Candidate (only when multipleCandidates is active): dashed Gold ring
                        Circle()
                            .stroke(theme.targetGold.opacity(0.75), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                            .frame(width: badgeSize + 7, height: badgeSize + 7)
                            .position(x: cx, y: cy)
                    } else if targetPCs.contains(pc) && isInsideBox {
                        // #3 Same PitchClass at other string/octave: very subtle thin ring (never overshadows Primary!)
                        Circle()
                            .stroke(theme.targetGold.opacity(0.32), lineWidth: 1.1)
                            .frame(width: badgeSize + 4, height: badgeSize + 4)
                            .position(x: cx, y: cy)
                    }
                }

                // Wave C12: Reference Note independent highlight (Mint dashed rounded square)
                if let rp = refPos, rp == thisPos && showTargetOverlay {
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(theme.accentMint, style: StrokeStyle(lineWidth: 2.4, dash: [4, 2]))
                        .frame(width: badgeSize + 10, height: badgeSize + 10)
                        .position(x: cx, y: cy)
                }

                if let marker = resolvedModeMarker(for: pc, context: ctx) {
                    noteBadge(marker: marker, size: badgeSize, emphasized: isInsideBox)
                        .overlay(alignment: .topTrailing) {
                            // Wave C04: Common Tone distinct diamond marker (◆)
                            if showTargetOverlay && commonPCs.contains(pc) && isInsideBox {
                                Rectangle()
                                    .fill(DS.Palette.overlayCyan)
                                    .frame(width: 6, height: 6)
                                    .rotationEffect(.degrees(45))
                                    .offset(x: 2, y: -2)
                            }
                        }
                        .opacity(effectiveOpacity)
                        .position(x: cx, y: cy)
                }
            }
        }
    }

    /// Wave C07 & C14: Clean curved directional arrow(s) synced to either Voice Leading OR Guide Tone Route A/B.
    @ViewBuilder
    private func voiceLeadingPathOverlay(
        startFret: Int,
        endFret: Int,
        stringCount: Int,
        cellWidth: CGFloat,
        rowHeight: CGFloat
    ) -> some View {
        let isGuideToneTab = (state.chordChangesSubTab == 1)
        let pairs: [(from: FretPosition, to: FretPosition, isPrimary: Bool)] = {
            if isGuideToneTab, let gt = state.activeGuideToneTransition {
                return [(gt.from.position, gt.to.position, true)]
            }
            let res = state.currentTargetResolution
            switch state.pathDisplayMode {
            case .recommendedPath:
                return res.primaryCandidate.map { [($0.referencePosition, $0.targetPosition, true)] } ?? []
            case .multipleCandidates:
                return Array(res.candidates.prefix(3).enumerated()).map { ($0.element.referencePosition, $0.element.targetPosition, $0.offset == 0) }
            case .targetOnly, .hidden:
                return []
            }
        }()

        Canvas { context, _ in
            for pair in pairs {
                let r = pair.from
                let t = pair.to
                guard r.fret >= startFret, r.fret <= endFret, t.fret >= startFret, t.fret <= endFret else { continue }
                guard r.stringIndex >= 0, r.stringIndex < stringCount, t.stringIndex >= 0, t.stringIndex < stringCount else { continue }

                let p1 = CGPoint(x: (CGFloat(r.fret - startFret) + 0.5) * cellWidth, y: (CGFloat(r.stringIndex) + 0.5) * rowHeight)
                let p2 = CGPoint(x: (CGFloat(t.fret - startFret) + 0.5) * cellWidth, y: (CGFloat(t.stringIndex) + 0.5) * rowHeight)
                let isPrimary = pair.isPrimary
                let strokeColor = isPrimary ? theme.targetGold : theme.targetGold.opacity(0.45)

                // Common tone on exact same position: show hold ring, NO unnecessary arrow (Wave C14)
                if p1 == p2 {
                    let rect = CGRect(x: p1.x - 20, y: p1.y - 20, width: 40, height: 40)
                    context.stroke(Path(ellipseIn: rect), with: .color(DS.Palette.overlayCyan), lineWidth: 2.4)
                    continue
                }

                let mid = CGPoint(x: (p1.x + p2.x) * 0.5, y: min(p1.y, p2.y) - 18)
                var path = Path()
                path.move(to: p1)
                path.addQuadCurve(to: p2, control: mid)
                if isPrimary {
                    context.stroke(path, with: .color(strokeColor), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                } else {
                    context.stroke(path, with: .color(strokeColor), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 3]))
                }

                let dx = p2.x - mid.x
                let dy = p2.y - mid.y
                let angle = atan2(dy, dx)
                let arrowLen: CGFloat = isPrimary ? 9.0 : 6.5
                let a1 = CGPoint(x: p2.x - arrowLen * cos(angle - 0.45), y: p2.y - arrowLen * sin(angle - 0.45))
                let a2 = CGPoint(x: p2.x - arrowLen * cos(angle + 0.45), y: p2.y - arrowLen * sin(angle + 0.45))
                var head = Path()
                head.move(to: a1)
                head.addLine(to: p2)
                head.addLine(to: a2)
                context.stroke(head, with: .color(strokeColor), style: StrokeStyle(lineWidth: isPrimary ? 2.6 : 1.5, lineCap: .round, lineJoin: .round))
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
        let fontSize = min(max(size * 0.48 * textScale, 11), size * 0.66)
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
                let isOutsideScale = !marker.inPrimaryScale && !marker.inSecondaryScale
                Circle()
                    .fill(emphasized ? theme.chordFillActive : theme.chordFillDimmed)
                    .overlay(
                        Circle()
                            .stroke(
                                isOutsideScale ? Color.orange : (emphasized ? theme.primaryText.opacity(0.65) : theme.chordStrokeDimmed),
                                style: isOutsideScale
                                    ? StrokeStyle(lineWidth: 2.0, dash: [3, 2])
                                    : StrokeStyle(lineWidth: emphasized ? 1.6 : 1.2)
                            )
                    )
                    .overlay(
                        Text(marker.label)
                            .font(.system(size: fontSize, weight: emphasized ? .bold : .semibold))
                            .foregroundStyle(emphasized ? theme.chordTextActive : theme.chordTextDimmed)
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
        startFret: Int,
        maxFret: Int,
        cellWidth: CGFloat,
        boardHeight: CGFloat
    ) -> some View {
        let clampedStart = max(box.startFret, startFret)
        let clampedEnd = min(box.endFret, maxFret)
        let xStart = CGFloat(clampedStart - startFret) * cellWidth
        let width = max(CGFloat(clampedEnd - clampedStart + 1) * cellWidth, cellWidth)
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
