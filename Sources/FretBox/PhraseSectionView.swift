import FretBoxCore
import SwiftUI

struct PhraseSectionView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    @AppStorage("com.nanonigit.FretBox.showLickTab") private var showLickTab: Bool = true

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        let advice = state.currentAdvice
        let tipCount = max(advice.items.count, 1)
        let safeTipIndex = ((state.phraseTipIndex % tipCount) + tipCount) % tipCount
        let currentItem = advice.items.isEmpty ? nil : advice.items[safeTipIndex]

        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                // Fixed-height advice slot prevents vertical layout jumps during backing playback
                let adviceHeight = ceil(22 * textScale)
                Group {
                    if let primaryTip = advice.primaryTip {
                        Text(primaryTip)
                            .font(.system(size: 14.5 * textScale, weight: .bold))
                            .foregroundStyle(theme.isDark ? Color(red: 0.99, green: 0.84, blue: 0.36) : Color(red: 0.14, green: 0.16, blue: 0.22))
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .help(primaryTip)
                    } else {
                        Text("現在のコードトーンはすべてスケール内に含まれています")
                            .font(.system(size: 12.5 * textScale, weight: .medium))
                            .foregroundStyle(theme.secondaryText.opacity(0.55))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: adviceHeight, maxHeight: adviceHeight, alignment: .leading)

                // Controls & Badges row (wraps cleanly on narrow windows)
                VStack(alignment: .leading, spacing: 5) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .center, spacing: 8) {
                            HStack(spacing: 3) {
                                Button {
                                    state.stepPhrase(by: -1)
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

                                Text(advice.items.isEmpty ? "0/0" : "\(safeTipIndex + 1)/\(tipCount)")
                                    .font(.system(size: 11.5 * min(textScale, 1.25), weight: .semibold, design: .monospaced))
                                    .foregroundStyle(theme.secondaryText)
                                    .frame(minWidth: 28)

                                Button {
                                    state.stepPhrase(by: 1)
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

                            // Quick Bar Length Filter (全 / 1小節 / 2小節 / 4小節 / 6小節+)
                            HStack(spacing: 2) {
                                ForEach([(nil as Int?, "全"), (1, "1小節"), (2, "2小節"), (4, "4小節"), (6, "6小節+")], id: \.1) { barVal, label in
                                    let active = state.selectedBarCountFilter == barVal
                                    Button {
                                        state.selectedBarCountFilter = barVal
                                        state.phraseTipIndex = 0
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

                            // Strict Scale-Only Filter
                            Button {
                                state.scaleStrictFilter.toggle()
                            } label: {
                                Text("スケール内のみ")
                                    .font(.system(size: 10 * min(textScale, 1.2), weight: state.scaleStrictFilter ? .bold : .medium))
                                    .padding(.horizontal, 6.5)
                                    .padding(.vertical, 3)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(state.scaleStrictFilter
                                                  ? Color(red: 0.16, green: 0.62, blue: 0.42)
                                                  : theme.controlBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .stroke(state.scaleStrictFilter
                                                            ? Color(red: 0.22, green: 0.78, blue: 0.54)
                                                            : theme.controlBorder, lineWidth: 1)
                                            )
                                    )
                                    .foregroundStyle(state.scaleStrictFilter ? Color.white : theme.secondaryText)
                            }
                            .buttonStyle(.plain)
                            .help("現在のスケール（＋重ねスケール）内の音だけで構成されたフレーズに絞り込む")

                            // Quick Position Box Filter ([全ポジ] [全囲み(①+②)] [① 5-8F] [② 12-15F] ...)
                            if !state.orderedPositionBoxes.isEmpty {
                                HStack(spacing: 2) {
                                    let allPosActive = state.boxSelectionMode == .allPositions
                                    Button {
                                        state.selectBoxMode(.allPositions)
                                    } label: {
                                        Text("全ポジ")
                                            .font(.system(size: 10 * min(textScale, 1.2), weight: allPosActive ? .bold : .medium))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 3)
                                            .background(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .fill(allPosActive ? theme.controlSelectedBackground : theme.controlBackground)
                                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(allPosActive ? theme.accentBlue : theme.controlBorder, lineWidth: 1))
                                            )
                                            .foregroundStyle(allPosActive ? Color.white : theme.primaryText)
                                    }
                                    .buttonStyle(.plain)

                                    if state.orderedPositionBoxes.count >= 2 {
                                        let allBoxesActive = state.boxSelectionMode == .allBoxes
                                        Button {
                                            state.selectBoxMode(.allBoxes)
                                        } label: {
                                            Text(state.allBoxesShortLabel)
                                                .font(.system(size: 10 * min(textScale, 1.2), weight: allBoxesActive ? .bold : .medium, design: .monospaced))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 3)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 4)
                                                        .fill(allBoxesActive ? Color(red: 0.12, green: 0.62, blue: 0.94) : theme.controlBackground)
                                                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(allBoxesActive ? Color(red: 0.14, green: 0.72, blue: 1.0) : theme.controlBorder, lineWidth: 1))
                                                )
                                                .foregroundStyle(allBoxesActive ? Color.white : theme.primaryText)
                                        }
                                        .buttonStyle(.plain)
                                        .help("いずれかの青い囲み内に全音が収まるフレーズ（囲み間の横移動・スライド含む）を表示")
                                    }

                                    ForEach(Array(state.orderedPositionBoxes.enumerated()), id: \.element.id) { idx, box in
                                        let active = state.boxSelectionMode == .single(box.id)
                                        let num = PositionBox.circledNumber(for: idx)
                                        Button {
                                            state.toggleSelectedBox(id: box.id)
                                        } label: {
                                            Text("\(num) \(box.startFret)-\(box.endFret)F")
                                                .font(.system(size: 10 * min(textScale, 1.2), weight: active ? .bold : .medium, design: .monospaced))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 3)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 4)
                                                        .fill(active ? Color(red: 0.12, green: 0.62, blue: 0.94) : theme.controlBackground)
                                                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(active ? Color(red: 0.14, green: 0.72, blue: 1.0) : theme.controlBorder, lineWidth: 1))
                                                )
                                                .foregroundStyle(active ? Color.white : theme.primaryText)
                                        }
                                        .buttonStyle(.plain)
                                        .help("\(num) \(box.startFret)〜\(box.endFret)F の範囲内だけで弾ける運指へ自動変換")
                                    }
                                }
                            }

                            if let item = currentItem {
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
                            }
                        }
                    }

                    if let item = currentItem {
                        Text(item.text)
                            .font(.system(size: 14.5 * textScale, weight: .medium))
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

                if let item = currentItem, showLickTab {
                    LickTabView(
                        state: state,
                        item: item,
                        theme: theme,
                        textScale: textScale
                    )
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Button {
                    state.settings.hideNonRoots.toggle()
                } label: {
                    Text(state.settings.hideNonRoots ? "見る" : "隠す")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(state.settings.hideNonRoots ? Color.white : theme.primaryText)
                        .frame(minWidth: 74)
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
}
