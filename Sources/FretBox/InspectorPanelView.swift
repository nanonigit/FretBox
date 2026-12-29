import FretBoxCore
import SwiftUI

/// Wave A04: Right-side Collapsible Inspector organized into 8 standard categories.
/// Shares AppState directly with main-screen controls so no state divergence can occur.
struct InspectorPanelView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    @State private var openFretboard: Bool = true
    @State private var openScale: Bool = true
    @State private var openChordTone: Bool = true
    @State private var openPosition: Bool = false
    @State private var openBacking: Bool = true
    @State private var openRhythm: Bool = false
    @State private var openMixer: Bool = true
    @State private var openDisplay: Bool = false

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        VStack(spacing: 0) {
            // Inspector Header
            HStack(spacing: DS.Spacing.sm) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 13 * textScale, weight: .semibold))
                    .foregroundStyle(theme.accentMint)
                Text("設定インスペクタ")
                    .font(DS.Typography.title(textScale, weight: .bold))
                    .foregroundStyle(theme.primaryText)
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: DS.Duration.panel)) {
                        state.showSettings = false
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11 * textScale, weight: .bold))
                        .foregroundStyle(theme.secondaryText)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(theme.controlBackground))
                }
                .buttonStyle(.plain)
                .help("インスペクタを閉じる（Esc / ⌘,）")
            }
            .padding(.horizontal, DS.Spacing.md)
            .padding(.vertical, DS.Spacing.sm)
            .background(theme.elevatedBackground)

            Divider().overlay(theme.cardBorder)

            ScrollView {
                VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                    // 1. 指板表示
                    inspectorSection(title: "1. 指板表示", icon: "guitars", isExpanded: $openFretboard) {
                        inspectorRow("表示モード") {
                            pillRow(FretboardDisplayMode.allCases, selection: $state.settings.displayMode, label: \.displayName)
                        }
                        inspectorRow("丸の文字") {
                            pillRow(MarkerLabelMode.allCases, selection: $state.settings.labelMode, label: \.displayName)
                        }
                        inspectorRow("フレット範囲") {
                            pillRow(FretRangeOption.allCases, selection: $state.settings.fretRange, label: \.displayName)
                        }
                        Toggle("暗記モード（ルート以外を隠す）", isOn: $state.settings.hideNonRoots)
                            .toggleStyle(.checkbox)
                            .font(DS.Typography.caption(textScale, weight: .medium))
                    }

                    // 2. スケール・音楽理論
                    inspectorSection(title: "2. スケール・音楽理論", icon: "music.note.list", isExpanded: $openScale) {
                        inspectorRow("メインスケール") {
                            Picker("", selection: $state.settings.selectedScale) {
                                ForEach(ScaleType.allCases) { s in
                                    Text(s.displayName).tag(s)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }

                        Toggle("スケールを重ねる（Dual Scale）", isOn: $state.settings.overlayEnabled)
                            .toggleStyle(.checkbox)
                            .font(DS.Typography.caption(textScale, weight: .semibold))

                        if state.settings.overlayEnabled {
                            Picker("", selection: $state.settings.overlayScale) {
                                ForEach(ScaleType.allCases) { s in
                                    Text(s.displayName).tag(s)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)

                            let guide = state.settings.selectedScale.overlayGuide(for: state.settings.overlayScale)
                            Text("\(guide.addedDegrees) 追加 → \(guide.character)")
                                .font(DS.Typography.caption(textScale))
                                .foregroundStyle(theme.isDark ? DS.Palette.overlayCyan : Color(hex: 0x055C73))
                        }

                        if state.settings.progression.isMultiBar {
                            Toggle("コードに合わせてスケール追従", isOn: $state.settings.followChordScale)
                                .toggleStyle(.checkbox)
                                .font(DS.Typography.caption(textScale))

                            inspectorRow(state.dominantBarLabel) {
                                Picker("", selection: $state.settings.v7Override) {
                                    let def = "\(state.settings.key.displayName(preferFlat: state.settings.key.prefersFlats)) \(state.settings.selectedScale.shortName)"
                                    ForEach(V7ScaleOverride.allCases) { opt in
                                        Text(opt.displayName(defaultLabel: def)).tag(opt)
                                    }
                                }
                                .labelsHidden()
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }

                    // 3. コードトーン
                    inspectorSection(title: "3. コードトーン", icon: "circle.grid.2x2", isExpanded: $openChordTone) {
                        let isScaleOnly = state.settings.displayMode == .scaleOnly
                        let options = SuperimpositionOption.availableOptions(
                            for: state.settings.progression,
                            activeBar: state.activeBar
                        )
                        inspectorRow("重ねコード") {
                            Picker("", selection: Binding(
                                get: { state.settings.superimposition },
                                set: { newVal in
                                    state.settings.superimposition = newVal
                                    if state.settings.displayMode == .scaleOnly {
                                        state.settings.displayMode = .both
                                        state.showToast("黄色い丸を表示するため「両方表示」に切替えました")
                                    }
                                }
                            )) {
                                ForEach(options) { opt in
                                    Text(opt.label(over: state.activeBar, preferFlat: state.settings.key.prefersFlats)).tag(opt)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }

                        inspectorRow("和音サイズ") {
                            pillRow(
                                VoicingSize.allCases,
                                selection: Binding(
                                    get: { state.settings.voicing },
                                    set: { newVal in
                                        state.settings.voicing = newVal
                                        if state.settings.displayMode == .scaleOnly {
                                            state.settings.displayMode = .both
                                            state.showToast("黄色い丸を表示するため「両方表示」に切替えました")
                                        }
                                    }
                                ),
                                label: \.displayName
                            )
                        }

                        if isScaleOnly {
                            Text("※ 現在「スケールのみ」表示です。変更すると自動で「両方表示」に切り替わります。")
                                .font(.system(size: 10 * textScale))
                                .foregroundStyle(theme.secondaryText)
                        }
                    }

                    // 4. ポジション
                    inspectorSection(title: "4. ポジション（最大6件）", icon: "rectangle.dashed", isExpanded: $openPosition) {
                        if state.orderedPositionBoxes.isEmpty {
                            Text("指板をドラッグすると青いポジション囲みを作成できます。")
                                .font(DS.Typography.caption(textScale))
                                .foregroundStyle(theme.secondaryText)
                        } else {
                            ForEach(Array(state.orderedPositionBoxes.enumerated()), id: \.element.id) { idx, box in
                                let selected = state.boxSelectionMode == .single(box.id)
                                HStack(spacing: DS.Spacing.xs) {
                                    Button {
                                        state.toggleSelectedBox(id: box.id)
                                    } label: {
                                        HStack(spacing: 5) {
                                            Text(PositionBox.circledNumber(for: idx))
                                                .font(DS.Typography.mono(textScale, size: 11, weight: .bold))
                                            Text("\(box.startFret)F – \(box.endFret)F")
                                                .font(DS.Typography.mono(textScale, size: 11, weight: .semibold))
                                        }
                                        .padding(.horizontal, DS.Spacing.sm)
                                        .padding(.vertical, 3)
                                        .background(
                                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                                .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                        )
                                        .foregroundStyle(selected ? theme.controlSelectedForeground : theme.primaryText)
                                    }
                                    .buttonStyle(.plain)

                                    Spacer()

                                    Button {
                                        state.removePositionBox(id: box.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 11 * textScale))
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        HStack(spacing: DS.Spacing.xs) {
                            Button("+ 囲み追加 (5–8F)") {
                                state.addPositionBox(startFret: 5, endFret: 8)
                            }
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .disabled(state.settings.positionBoxes.count >= PositionBox.maxBoxCount)

                            Spacer()

                            Toggle("スケール内のみ", isOn: $state.scaleStrictFilter)
                                .toggleStyle(.checkbox)
                                .font(DS.Typography.caption(textScale))
                        }
                    }

                    // 5. バッキング
                    inspectorSection(title: "5. バッキング", icon: "pianokeys", isExpanded: $openBacking) {
                        inspectorRow("グルーヴ") {
                            Picker("", selection: Binding(
                                get: { state.backingStyle },
                                set: { state.selectBackingStyle($0) }
                            )) {
                                ForEach(BackingStyle.allCases) { style in
                                    Text(style.displayName).tag(style)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: .infinity)
                        }

                        inspectorRow("鍵盤音色") {
                            pillRow(KeyboardTone.allCases, selection: $state.keyboardTone, label: \.displayName)
                        }

                        inspectorRow("鍵盤奏法") {
                            pillRow(PlayStyle.allCases, selection: $state.settings.organStyle, label: \.displayName)
                        }

                        inspectorRow("ベース奏法") {
                            pillRow(PlayStyle.allCases, selection: $state.settings.bassStyle, label: \.displayName)
                        }

                        inspectorRow("コード表記") {
                            pillRow(ChordBarDisplayStyle.allCases, selection: $state.settings.chordBarDisplayStyle, label: \.shortName)
                        }
                    }

                    // 6. リズム・メトロノーム
                    inspectorSection(title: "6. リズム・メトロノーム", icon: "metronome", isExpanded: $openRhythm) {
                        inspectorRow("リズム音源") {
                            pillRow(RhythmMode.allCases, selection: $state.settings.rhythmMode, label: \.displayName)
                        }

                        inspectorRow("クリック音色") {
                            pillRow(ClickSound.allCases, selection: $state.settings.clickSound, label: \.displayName)
                                .disabled(state.settings.rhythmMode != .click)
                        }

                        inspectorRow("拍パターン") {
                            pillRow(ClickPattern.allCases, selection: $state.clickPattern, label: \.displayName)
                        }

                        inspectorRow("ノリ") {
                            pillRow(GrooveFeel.allCases, selection: $state.settings.grooveFeel, label: \.displayName)
                        }

                        Toggle("1拍目にアクセント", isOn: $state.settings.accentBeatOne)
                            .toggleStyle(.checkbox)
                            .font(DS.Typography.caption(textScale))
                            .disabled(state.settings.rhythmMode != .click)

                        Toggle("4小節目ドラムフィル＆クラッシュ", isOn: $state.drumFillEnabled)
                            .toggleStyle(.checkbox)
                            .font(DS.Typography.caption(textScale))
                            .disabled(state.settings.rhythmMode != .drums)
                    }

                    // 7. 音量・ミキサー
                    inspectorSection(title: "7. 音量・ミキサー", icon: "speaker.wave.2", isExpanded: $openMixer) {
                        mixerRow(
                            title: state.keyboardTone.displayName,
                            isOn: $state.settings.organEnabled,
                            volume: $state.settings.organVolume
                        )
                        mixerRow(
                            title: "ベース",
                            isOn: $state.settings.bassEnabled,
                            volume: $state.settings.bassVolume
                        )
                        mixerRow(
                            title: "リズム",
                            isOn: $state.settings.rhythmEnabled,
                            volume: $state.settings.rhythmVolume
                        )

                        HStack(spacing: DS.Spacing.xs) {
                            Text("ターゲット試聴")
                                .font(DS.Typography.caption(textScale, weight: .semibold))
                                .foregroundStyle(theme.targetGold)
                                .frame(width: 72, alignment: .leading)
                            Slider(value: $state.targetPreviewVolume, in: 0...100, step: 1)
                                .tint(theme.targetGold)
                            Text("\(Int(state.targetPreviewVolume))")
                                .font(DS.Typography.mono(textScale, size: 10.5, weight: .semibold))
                                .foregroundStyle(theme.secondaryText)
                                .frame(width: 28, alignment: .trailing)
                        }
                    }

                    // 8. 表示・アクセシビリティ
                    inspectorSection(title: "8. 表示・アクセシビリティ", icon: "textformat.size", isExpanded: $openDisplay) {
                        inspectorRow("テーマ") {
                            pillRow(ThemeMode.allCases, selection: $state.settings.themeMode, label: \.displayName)
                        }

                        inspectorRow("文字サイズ") {
                            pillRow(TextSizeOption.allCases, selection: $state.settings.textSize, label: \.displayName)
                        }

                        Toggle("カスタム配置（⋮⋮ドラッグ並べ替え）", isOn: $state.useCustomSectionOrder)
                            .toggleStyle(.checkbox)
                            .font(DS.Typography.caption(textScale))

                        if state.useCustomSectionOrder {
                            Button("セクション配置を初期順に戻す") {
                                state.resetSectionOrder()
                            }
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                        }

                        HStack {
                            Spacer()
                            Button("設定を初期状態に戻す") {
                                state.resetToDefaults()
                            }
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(DS.Palette.dangerCoral)
                        }
                    }
                }
                .padding(DS.Spacing.md)
            }
        }
        .frame(width: 312)
        .background(theme.cardBackground)
        .overlay(alignment: .leading) {
            Divider().overlay(theme.cardBorder)
        }
    }

    // MARK: - Helpers

    private func inspectorSection<Content: View>(
        title: String,
        icon: String,
        isExpanded: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        DisclosureGroup(isExpanded: isExpanded) {
            VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                content()
            }
            .padding(.top, DS.Spacing.xs)
        } label: {
            HStack(spacing: DS.Spacing.xs) {
                Image(systemName: icon)
                    .font(.system(size: 11 * textScale, weight: .semibold))
                    .foregroundStyle(theme.accentMint)
                    .frame(width: 16)
                Text(title)
                    .font(DS.Typography.label(textScale, weight: .bold))
                    .foregroundStyle(theme.primaryText)
            }
        }
        .padding(DS.Spacing.sm)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.sm)
                .fill(theme.elevatedBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .stroke(theme.cardBorder, lineWidth: DS.Border.hairline)
                )
        )
    }

    private func inspectorRow<Control: View>(_ label: String, @ViewBuilder control: () -> Control) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(DS.Typography.caption(textScale, weight: .semibold))
                .foregroundStyle(theme.secondaryText)
            control()
        }
    }

    private func pillRow<T: Identifiable & Hashable>(
        _ options: [T],
        selection: Binding<T>,
        label: KeyPath<T, String>
    ) -> some View {
        HStack(spacing: 3) {
            ForEach(options) { opt in
                let selected = selection.wrappedValue == opt
                Button {
                    selection.wrappedValue = opt
                } label: {
                    Text(opt[keyPath: label])
                        .font(.system(size: 10 * textScale, weight: selected ? .bold : .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 22)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .stroke(selected ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline)
                                )
                        )
                        .foregroundStyle(selected ? theme.controlSelectedForeground : theme.primaryText)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func mixerRow(title: String, isOn: Binding<Bool>, volume: Binding<Double>) -> some View {
        HStack(spacing: DS.Spacing.xs) {
            Toggle(title, isOn: isOn)
                .toggleStyle(.checkbox)
                .font(DS.Typography.caption(textScale, weight: .semibold))
                .frame(width: 72, alignment: .leading)

            Slider(value: volume, in: 0...100, step: 1)
                .tint(theme.accentMint)
                .disabled(!isOn.wrappedValue)

            Text("\(Int(volume.wrappedValue))")
                .font(DS.Typography.mono(textScale, size: 10.5, weight: .semibold))
                .foregroundStyle(theme.secondaryText)
                .frame(width: 28, alignment: .trailing)
        }
    }
}
