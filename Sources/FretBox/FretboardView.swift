import FretBoxCore
import SwiftUI

struct FretboardView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    @State private var draftStartFret: Int? = nil
    @State private var draftEndFret: Int? = nil
    @State private var resizingBoxID: UUID? = nil
    @State private var resizingEdge: ResizeEdge? = nil
    @State private var tipIndex: Int = 0
    @State private var showLickTab: Bool = true

    private enum ResizeEdge {
        case left
        case right
    }

    private let inlayFrets: Set<Int> = [3, 5, 7, 9, 12, 15, 17, 19, 21]
    private let labelColumnWidth: CGFloat = 34

    var body: some View {
        let fretNumberHeight: CGFloat = ceil(18 * textScale)
        let cardHeight: CGFloat = (state.settings.instrument == .guitar ? 252 : 186) + fretNumberHeight

        VStack(alignment: .leading, spacing: 10) {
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

                            // 4. Existing interactive PositionBoxes
                            ForEach(state.settings.positionBoxes) { box in
                                if box.startFret <= maxFret {
                                    positionBoxOverlay(
                                        box: box,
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
                .padding(.vertical, 8)
                .padding(.trailing, 8)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(theme.cardBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(theme.cardBorder, lineWidth: 1.5)
                        )
                )
            }
            .frame(height: cardHeight)

            // Improvisation Advice + Tip Carousel + Artist-Style TAB + Hide/Show toggle
            let advice = ImprovAdvisor.advice(
                context: state.activeContext,
                superimposition: state.settings.superimposition,
                voicing: state.settings.voicing,
                displayMode: state.settings.displayMode,
                labelMode: state.settings.labelMode,
                instrument: state.settings.instrument,
                overlayScale: state.settings.overlayEnabled ? state.settings.overlayScale : nil,
                genreFilter: state.selectedGenreFilter,
                barCountFilter: state.selectedBarCountFilter,
                favoritesOnly: state.favoritesOnlyFilter,
                favoriteIDs: Set(state.settings.favoritePhraseIDs)
            )
            let tipCount = max(advice.items.count, 1)
            let safeTipIndex = ((tipIndex % tipCount) + tipCount) % tipCount
            let currentItem = advice.items.isEmpty ? nil : advice.items[safeTipIndex]

            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    if let primaryTip = advice.primaryTip {
                        Text(primaryTip)
                            .font(.system(size: 15 * textScale, weight: .bold))
                            .foregroundStyle(theme.isDark ? Color(red: 0.99, green: 0.84, blue: 0.36) : Color(red: 0.14, green: 0.16, blue: 0.22))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if let item = currentItem {
                        HStack(alignment: .center, spacing: 8) {
                            HStack(spacing: 3) {
                                Button {
                                    tipIndex = (safeTipIndex - 1 + tipCount) % tipCount
                                } label: {
                                    Text("◁")
                                        .font(.system(size: 11 * min(textScale, 1.25), weight: .bold))
                                        .frame(width: 24, height: 22)
                                        .background(
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(theme.controlBackground)
                                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1))
                                        )
                                        .foregroundStyle(theme.primaryText)
                                }
                                .buttonStyle(.plain)
                                .help("前のヒント")

                                Text("\(safeTipIndex + 1)/\(tipCount)")
                                    .font(.system(size: 11.5 * min(textScale, 1.25), weight: .semibold, design: .monospaced))
                                    .foregroundStyle(theme.secondaryText)
                                    .frame(minWidth: 28)

                                Button {
                                    tipIndex = (safeTipIndex + 1) % tipCount
                                } label: {
                                    Text("▷")
                                        .font(.system(size: 11 * min(textScale, 1.25), weight: .bold))
                                        .frame(width: 24, height: 22)
                                        .background(
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(theme.controlBackground)
                                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1))
                                        )
                                        .foregroundStyle(theme.primaryText)
                                }
                                .buttonStyle(.plain)
                                .help("次のヒント")
                            }

                            // Quick Bar Length Filter (全 / 1小節 / 2小節 / 4小節)
                            HStack(spacing: 2) {
                                ForEach([(nil as Int?, "全"), (1, "1小節"), (2, "2小節"), (4, "4小節")], id: \.1) { barVal, label in
                                    let active = state.selectedBarCountFilter == barVal
                                    Button {
                                        state.selectedBarCountFilter = barVal
                                        tipIndex = 0
                                    } label: {
                                        Text(label)
                                            .font(.system(size: 10 * min(textScale, 1.2), weight: active ? .bold : .medium))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 3)
                                            .background(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(active ? theme.accentBlue : theme.controlBorder, lineWidth: 1))
                                            )
                                            .foregroundStyle(active ? Color.white : theme.primaryText)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Text(item.styleName)
                                .font(.system(size: 12 * min(textScale, 1.25), weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2.5)
                                .background(
                                    Capsule()
                                        .fill(theme.accentBlue.opacity(theme.isDark ? 0.26 : 0.14))
                                        .overlay(Capsule().stroke(theme.accentBlue.opacity(0.6), lineWidth: 1))
                                )
                                .foregroundStyle(theme.isDark ? Color(red: 0.72, green: 0.87, blue: 1.0) : theme.accentBlue)

                            if let genre = item.genre {
                                Text(genre.displayName)
                                    .font(.system(size: 10.5 * min(textScale, 1.2), weight: .semibold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        Capsule()
                                            .fill(theme.controlBackground)
                                            .overlay(Capsule().stroke(theme.controlBorder, lineWidth: 1))
                                    )
                                    .foregroundStyle(theme.secondaryText)
                            }

                            Button {
                                state.toggleFavorite(phraseID: item.id)
                            } label: {
                                let fav = state.isFavorite(phraseID: item.id)
                                Image(systemName: fav ? "star.fill" : "star")
                                    .font(.system(size: 12))
                                    .foregroundStyle(fav ? Color(red: 0.98, green: 0.78, blue: 0.16) : theme.secondaryText)
                            }
                            .buttonStyle(.plain)
                            .help("お気に入りに登録 / 解除")

                            Text(item.text)
                                .font(.system(size: 14.5 * textScale, weight: .medium))
                                .foregroundStyle(theme.primaryText.opacity(0.94))
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if showLickTab {
                            LickTabView(
                                state: state,
                                item: item,
                                theme: theme,
                                textScale: textScale
                            )
                        }
                    }

                    Text("囲みの ● を動かして幅を調整、指板をドラッグして新しい囲みを作れます（最大6個）。")
                        .font(.system(size: 12 * textScale))
                        .foregroundStyle(theme.secondaryText)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    Button {
                        state.settings.hideNonRoots.toggle()
                    } label: {
                        Text(state.settings.hideNonRoots ? "見る" : "隠す")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(state.settings.hideNonRoots ? Color.white : theme.primaryText)
                            .frame(minWidth: 68)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(state.settings.hideNonRoots ? Color.orange : theme.controlBackground)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5)
                                            .stroke(theme.controlBorder, lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        showLickTab.toggle()
                    } label: {
                        Text(showLickTab ? "TAB隠す" : "TAB表示")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(theme.primaryText)
                            .frame(minWidth: 74)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(theme.controlBackground)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5)
                                            .stroke(theme.controlBorder, lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.showPhraseBrowser = true
                    } label: {
                        Text("辞典(\(PhraseDatabase.shared.allPhrases.count))")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(theme.isDark ? Color(red: 0.72, green: 0.87, blue: 1.0) : theme.accentBlue)
                            .frame(minWidth: 74)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(theme.accentBlue.opacity(theme.isDark ? 0.20 : 0.10))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5)
                                            .stroke(theme.accentBlue.opacity(0.55), lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .help("全フレーズ辞典（ジャンル検索・お気に入り・重ね技一覧）を開く")
                }
            }
        }
        .onChange(of: state.activeContext.scale) { _, _ in
            if state.pendingPhraseIDToFocus == nil { tipIndex = 0 }
        }
        .onChange(of: state.settings.instrument) { _, _ in
            if state.pendingPhraseIDToFocus == nil { tipIndex = 0 }
        }
        .onChange(of: state.settings.overlayEnabled) { _, _ in
            if state.pendingPhraseIDToFocus == nil { tipIndex = 0 }
        }
        .onChange(of: state.settings.overlayScale) { _, _ in
            if state.pendingPhraseIDToFocus == nil { tipIndex = 0 }
        }
        .onChange(of: state.pendingPhraseIDToFocus) { _, newID in
            guard let targetID = newID else { return }
            let currentAdvice = ImprovAdvisor.advice(
                context: state.activeContext,
                superimposition: state.settings.superimposition,
                voicing: state.settings.voicing,
                displayMode: state.settings.displayMode,
                labelMode: state.settings.labelMode,
                instrument: state.settings.instrument,
                overlayScale: state.settings.overlayEnabled ? state.settings.overlayScale : nil
            )
            if let idx = currentAdvice.items.firstIndex(where: { $0.id == targetID }) {
                tipIndex = idx
            }
            state.pendingPhraseIDToFocus = nil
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
        let boxes = state.settings.positionBoxes
        let hasBoxes = !boxes.isEmpty
        let badgeSize = min(min(cellWidth * 0.78, rowHeight * 0.78), 28.0)

        ForEach(0..<stringCount, id: \.self) { sIdx in
            ForEach(0..<fretCount, id: \.self) { fret in
                let pc = state.settings.instrument.pitchClass(stringIndex: sIdx, fret: fret)
                if let marker = FretboardCalculator.marker(
                    for: pc,
                    context: ctx,
                    displayMode: state.settings.displayMode,
                    labelMode: state.settings.labelMode,
                    hideNonRoots: state.settings.hideNonRoots
                ) {
                    let isInsideBox = !hasBoxes || boxes.contains(where: { $0.contains(fret: fret) })
                    noteBadge(marker: marker, size: badgeSize, emphasized: isInsideBox)
                        .position(
                            x: (CGFloat(fret) + 0.5) * cellWidth,
                            y: (CGFloat(sIdx) + 0.5) * rowHeight
                        )
                }
            }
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
        maxFret: Int,
        cellWidth: CGFloat,
        boardHeight: CGFloat
    ) -> some View {
        let clampedEnd = min(box.endFret, maxFret)
        let xStart = CGFloat(box.startFret) * cellWidth
        let width = max(CGFloat(clampedEnd - box.startFret + 1) * cellWidth, cellWidth)

        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.blue.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color(red: 0.14, green: 0.42, blue: 0.86), lineWidth: 2.2)
                )
                .allowsHitTesting(false)

            // Delete (×) button
            Button {
                state.removePositionBox(id: box.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 17, height: 17)
                    .background(Color(red: 0.14, green: 0.42, blue: 0.86), in: RoundedRectangle(cornerRadius: 3))
            }
            .buttonStyle(.plain)
            .offset(x: 2, y: -9)
            .help("\(box.startFret)〜\(box.endFret)フレットの囲みを消す")

            // Left resize handle
            Circle()
                .fill(Color(red: 0.14, green: 0.42, blue: 0.86))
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
