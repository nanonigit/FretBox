import FretBoxCore
import SwiftUI

struct PhraseSectionView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    @AppStorage("com.nanonigit.FretBox.showLickTab") private var showLickTab: Bool = true
    @State private var showFilterPopover: Bool = false

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        let advice = state.currentAdvice
        let tipCount = max(advice.items.count, 1)
        let safeTipIndex = ((state.phraseTipIndex % tipCount) + tipCount) % tipCount
        let currentItem = advice.items.isEmpty ? nil : advice.items[safeTipIndex]

        VStack(alignment: .leading, spacing: 5) {
            phraseHeaderRow(
                advice: advice,
                tipCount: tipCount,
                safeTipIndex: safeTipIndex,
                currentItem: currentItem
            )

            if let item = currentItem, showLickTab {
                LickTabView(
                    state: state,
                    item: item,
                    theme: theme,
                    textScale: textScale
                )
            } else {
                phraseDescriptionRow(currentItem: currentItem)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .onChange(of: state.activeContext.scale) { _, _ in
            if state.pendingPhraseIDToFocus == nil { state.phraseTipIndex = 0 }
        }
        .onChange(of: state.settings.instrument) { _, _ in
            if state.pendingPhraseIDToFocus == nil { state.phraseTipIndex = 0 }
        }
        .onChange(of: state.settings.overlayEnabled) { _, _ in
            if state.pendingPhraseIDToFocus == nil { state.phraseTipIndex = 0 }
        }
        .onChange(of: state.settings.overlayScale) { _, _ in
            if state.pendingPhraseIDToFocus == nil { state.phraseTipIndex = 0 }
        }
        .onChange(of: state.pendingPhraseIDToFocus) { _, newID in
            guard let targetID = newID else { return }
            let currentAdvice = state.currentAdvice
            if let idx = currentAdvice.items.firstIndex(where: { $0.id == targetID }) {
                state.phraseTipIndex = idx
            }
            state.pendingPhraseIDToFocus = nil
        }
    }

    // MARK: - Row 1: Filter Bar + Utility Controls

    private var filterToolbarRow: some View {
        HStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    barCountFilterGroup
                    verticalSep
                    scaleStrictButton
                    if !state.orderedPositionBoxes.isEmpty {
                        verticalSep
                        positionBoxFilterGroup
                    }
                }
            }

            Spacer(minLength: 4)

            utilityButtonsGroup
        }
    }

    private var barCountFilterGroup: some View {
        let s = textScale
        let options: [(Int?, String)] = [(nil, "全"), (1, "1"), (2, "2"), (4, "4"), (6, "6+")]
        return HStack(spacing: 4) {
            Text("小節")
                .font(.system(size: 10.5 * s, weight: .semibold))
                .foregroundStyle(theme.secondaryText)

            HStack(spacing: 2) {
                ForEach(options, id: \.1) { barVal, label in
                    let active = state.selectedBarCountFilter == barVal
                    Button {
                        state.selectedBarCountFilter = barVal
                        state.phraseTipIndex = 0
                    } label: {
                        Text(label)
                            .font(.system(size: 10.5 * s, weight: active ? .bold : .medium, design: .monospaced))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(active ? theme.accentBlue : theme.controlBorder, lineWidth: 1))
                            )
                            .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var scaleStrictButton: some View {
        let s = textScale
        let on = state.scaleStrictFilter
        let fillColor: Color = on ? Color(red: 0.16, green: 0.62, blue: 0.42) : theme.controlBackground
        let strokeColor: Color = on ? Color(red: 0.22, green: 0.78, blue: 0.54) : theme.controlBorder
        return Button {
            state.scaleStrictFilter.toggle()
        } label: {
            Text(on ? "スケール内のみ" : "スケール外も含む")
                .font(.system(size: 10.5 * s, weight: on ? .bold : .medium))
                .padding(.horizontal, 7.5)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(fillColor)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(strokeColor, lineWidth: 1))
                )
                .foregroundStyle(on ? Color.white : theme.secondaryText)
        }
        .buttonStyle(.plain)
        .help(on
              ? "現在のスケール（＋重ねスケール）内の音だけで弾けるフレーズのみ表示中。クリックするとスケール外の経過音を含むフレーズも表示します"
              : "スケール外の経過音を含むフレーズも表示中。クリックすると現在のスケール（＋重ねスケール）内の音だけに絞り込みます")
    }

    private var positionBoxFilterGroup: some View {
        let s = textScale
        let allPosActive = state.boxSelectionMode == .allPositions
        let allBoxesActive = state.boxSelectionMode == .allBoxes
        let boxes = state.orderedPositionBoxes

        return HStack(spacing: 4) {
            Text("位置")
                .font(.system(size: 10.5 * s, weight: .semibold))
                .foregroundStyle(theme.secondaryText)

            HStack(spacing: 2) {
                Button {
                    state.selectBox(id: nil)
                } label: {
                    Text("全ポジ")
                        .font(.system(size: 10.5 * s, weight: allPosActive ? .bold : .medium))
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(allPosActive ? theme.controlSelectedBackground : theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(allPosActive ? theme.accentBlue : theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(allPosActive ? theme.controlSelectedForeground : theme.primaryText)
                }
                .buttonStyle(.plain)

                if boxes.count >= 2 {
                    let nums = boxes.indices.map { PositionBox.circledNumber(for: $0) }.joined(separator: "+")
                    Button {
                        state.selectBoxMode(allBoxesActive ? .allPositions : .allBoxes)
                    } label: {
                        Text("全囲み(\(nums))")
                            .font(.system(size: 10 * s, weight: allBoxesActive ? .bold : .medium, design: .monospaced))
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(allBoxesActive ? Color(red: 0.10, green: 0.56, blue: 0.88) : theme.controlBackground)
                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(allBoxesActive ? Color(red: 0.24, green: 0.78, blue: 1.0) : theme.controlBorder, lineWidth: 1))
                            )
                            .foregroundStyle(allBoxesActive ? Color.white : theme.primaryText)
                    }
                    .buttonStyle(.plain)
                    .help("いずれかの青い囲み内に全音が収まるフレーズ（囲み間の横移動・スライド含む）を表示")
                }

                ForEach(Array(boxes.enumerated()), id: \.element.id) { idx, box in
                    let active = state.boxSelectionMode == .single(box.id)
                    let num = PositionBox.circledNumber(for: idx)
                    Button {
                        state.toggleSelectedBox(id: box.id)
                    } label: {
                        Text("\(num) \(box.startFret)-\(box.endFret)F")
                            .font(.system(size: 10 * s, weight: active ? .bold : .medium, design: .monospaced))
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(active ? Color(red: 0.12, green: 0.62, blue: 0.94) : theme.controlBackground)
                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(active ? Color(red: 0.14, green: 0.72, blue: 1.0) : theme.controlBorder, lineWidth: 1))
                            )
                            .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                    }
                    .buttonStyle(.plain)
                    .help("\(num) \(box.startFret)〜\(box.endFret)F の範囲内だけで弾ける運指へ自動変換")
                }
            }
        }
    }

    private var utilityButtonsGroup: some View {
        HStack(spacing: 5) {
            Button {
                showLickTab.toggle()
            } label: {
                Text(showLickTab ? "TAB表示中" : "TABを開く")
                    .font(.system(size: 10.5 * textScale, weight: .semibold))
                    .foregroundStyle(showLickTab ? theme.primaryText : theme.secondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(theme.controlBackground)
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.controlBorder, lineWidth: 1))
                    )
            }
            .buttonStyle(.plain)
            .help("TAB譜の表示 / 非表示を切替")

            Button {
                state.showPhraseBrowser = true
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "book.closed")
                        .font(.system(size: 10 * textScale, weight: .semibold))
                    Text("辞典(\(PhraseDatabase.shared.allPhrases.count))")
                        .font(.system(size: 10.5 * textScale, weight: .bold))
                }
                .foregroundStyle(theme.isDark ? Color(red: 0.72, green: 0.87, blue: 1.0) : theme.accentBlue)
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(theme.accentBlue.opacity(theme.isDark ? 0.22 : 0.12))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.accentBlue.opacity(0.60), lineWidth: 1))
                )
            }
            .buttonStyle(.plain)
            .help("全フレーズ辞典（ジャンル検索・お気に入り・重ね技一覧）を開く")
        }
    }

    // MARK: - Row 2: Stepper + Current Phrase Badges + Fixed-Height Advice

    private func phraseHeaderRow(
        advice: ImprovAdvice,
        tipCount: Int,
        safeTipIndex: Int,
        currentItem: ScaleTipItem?
    ) -> some View {
        let s = textScale
        let adviceHeight = ceil(20 * s)

        return HStack(alignment: .center, spacing: 8) {
            // Stepper (◁ 6/51 ▷)
            HStack(spacing: 3) {
                Button {
                    state.stepPhrase(by: -1)
                } label: {
                    Text("◁")
                        .font(.system(size: 11 * s, weight: .bold))
                        .frame(width: 24, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)
                .help("前のフレーズ（←）")

                Text(advice.items.isEmpty ? "0/0" : "\(safeTipIndex + 1)/\(tipCount)")
                    .font(.system(size: 11.5 * s, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.primaryText)
                    .frame(minWidth: 34)

                Button {
                    state.stepPhrase(by: 1)
                } label: {
                    Text("▷")
                        .font(.system(size: 11 * s, weight: .bold))
                        .frame(width: 24, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)
                .help("次のフレーズ（→）")
            }

            if let item = currentItem {
                Button {
                    state.toggleFavorite(phraseID: item.id)
                } label: {
                    let fav = state.isFavorite(phraseID: item.id)
                    Image(systemName: fav ? "star.fill" : "star")
                        .font(.system(size: 13 * textScale))
                        .foregroundStyle(fav ? Color(red: 0.98, green: 0.78, blue: 0.16) : theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("お気に入りに登録 / 解除")

                Text(item.styleName)
                    .font(.system(size: 12 * s, weight: .bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 2.5)
                    .background(
                        Capsule()
                            .fill(theme.accentBlue.opacity(theme.isDark ? 0.26 : 0.14))
                            .overlay(Capsule().stroke(theme.accentBlue.opacity(0.6), lineWidth: 1))
                    )
                    .foregroundStyle(theme.isDark ? Color(red: 0.72, green: 0.87, blue: 1.0) : theme.accentBlue)
                    .lineLimit(1)

                if let genre = item.genre {
                    Text(genre.displayName)
                        .font(.system(size: 10.5 * textScale, weight: .semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(theme.controlBackground)
                                .overlay(Capsule().stroke(theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(theme.secondaryText)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            // Priority 3: Phrase Filters folded into a compact Popover + Dictionary button
            Button {
                showFilterPopover.toggle()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .font(.system(size: 10.5 * s, weight: .semibold))
                    Text("絞り込み")
                        .font(.system(size: 10.5 * s, weight: .semibold))
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(theme.controlBackground)
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.controlBorder, lineWidth: 1))
                )
                .foregroundStyle(theme.primaryText)
            }
            .buttonStyle(.plain)
            .help("小節数・スケール内厳密フィルタ・ポジション絞り込み")
            .popover(isPresented: $showFilterPopover, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("フレーズ絞り込み条件")
                        .font(DS.Typography.label(textScale, weight: .bold))
                        .foregroundStyle(theme.primaryText)
                    barCountFilterGroup
                    scaleStrictButton
                    if !state.orderedPositionBoxes.isEmpty {
                        positionBoxFilterGroup
                    }
                }
                .padding(12)
                .frame(minWidth: 320)
                .preferredColorScheme(state.settings.themeMode.colorScheme)
            }

            utilityButtonsGroup

            // Fixed-height chord-tone advice (zero vertical jump during backing playback)
            Group {
                if let primaryTip = advice.primaryTip {
                    Text(primaryTip)
                        .font(.system(size: 11.5 * s, weight: .bold))
                        .foregroundStyle(theme.isDark ? Color(red: 0.99, green: 0.84, blue: 0.36) : Color(red: 0.65, green: 0.42, blue: 0.02))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .help(primaryTip)
                } else {
                    Text("現在のコードトーンはすべてスケール内です")
                        .font(.system(size: 11 * textScale, weight: .medium))
                        .foregroundStyle(theme.secondaryText.opacity(0.55))
                        .lineLimit(1)
                }
            }
            .frame(minHeight: adviceHeight, maxHeight: adviceHeight, alignment: .trailing)
        }
    }

    @ViewBuilder
    private func phraseDescriptionRow(currentItem: ScaleTipItem?) -> some View {
        if let item = currentItem {
            Text(item.text)
                .font(.system(size: 13.5 * textScale, weight: .medium))
                .foregroundStyle(theme.primaryText.opacity(0.94))
                .fixedSize(horizontal: false, vertical: true)
        } else if !state.activeConstraintBoxes.isEmpty || state.scaleStrictFilter {
            Text("この囲み＆スケール条件に収まるフレーズがありません（囲みを広げるか『全ポジ』をお試しください）")
                .font(.system(size: 12 * textScale))
                .foregroundStyle(theme.secondaryText)
        } else {
            Text("この小節数のフレーズはありません（「全」に戻すとすべて表示されます）")
                .font(.system(size: 12 * textScale))
                .foregroundStyle(theme.secondaryText)
        }
    }

    private var verticalSep: some View {
        Rectangle()
            .fill(theme.controlBorder)
            .frame(width: 1, height: 14)
    }
}
