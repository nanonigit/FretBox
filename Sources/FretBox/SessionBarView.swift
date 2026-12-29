import FretBoxCore
import SwiftUI

/// Region 2: Priority-2 Session Bar (Key · Scale · Overlay · Compact Sound Popover for Priority-3 Groove/Tone).
struct SessionBarView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var showOverlayPopover: Bool = false
    @State private var showSoundPopover: Bool = false

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    private static let primaryScales: [ScaleType] = [
        .minorPentatonic, .majorPentatonic, .blues, .major, .naturalMinor
    ]

    var body: some View {
        HStack(spacing: DS.Spacing.md) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DS.Spacing.md) {
                    // Key Picker (Priority 2)
                    HStack(spacing: DS.Spacing.xs) {
                        Text("キー")
                            .font(DS.Typography.caption(textScale, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)

                        Picker("", selection: $state.settings.key) {
                            ForEach(PitchClass.allCases) { pc in
                                Text(pc.displayName(preferFlat: false)).tag(pc)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 62)
                    }

                    Divider().frame(height: 16)

                    // Quick Scales + Other Scales Menu (Priority 2)
                    HStack(spacing: DS.Spacing.xxs) {
                        ForEach(Self.primaryScales) { scale in
                            let selected = state.settings.displayMode != .chordTonesOnly && state.settings.selectedScale == scale
                            Button {
                                state.selectQuickScale(scale)
                            } label: {
                                Text(scale.shortName)
                                    .font(DS.Typography.caption(textScale, weight: selected ? .bold : .medium))
                                    .padding(.horizontal, DS.Spacing.sm)
                                    .frame(height: DS.ControlHeight.compact)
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

                        Menu {
                            ForEach(ScaleType.allCases.filter { !Self.primaryScales.contains($0) }) { scale in
                                Button {
                                    state.selectQuickScale(scale)
                                } label: {
                                    if state.settings.selectedScale == scale {
                                        Label(scale.displayName, systemImage: "checkmark")
                                    } else {
                                        Text(scale.displayName)
                                    }
                                }
                            }
                        } label: {
                            let isOther = !Self.primaryScales.contains(state.settings.selectedScale) && state.settings.displayMode != .chordTonesOnly
                            HStack(spacing: 3) {
                                Text(isOther ? state.settings.selectedScale.shortName : "他スケール")
                                    .font(DS.Typography.caption(textScale, weight: isOther ? .bold : .medium))
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 8.5 * textScale, weight: .bold))
                            }
                            .padding(.horizontal, DS.Spacing.sm)
                            .frame(height: DS.ControlHeight.compact)
                            .background(
                                RoundedRectangle(cornerRadius: DS.Radius.xs)
                                    .fill(isOther ? theme.controlSelectedBackground : theme.controlBackground)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                                            .stroke(isOther ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline)
                                    )
                            )
                            .foregroundStyle(isOther ? theme.controlSelectedForeground : theme.primaryText)
                        }
                        .menuStyle(.borderlessButton)
                        .fixedSize()

                        // Overlay (+重ね) — Priority 3 in Popover
                        Button {
                            showOverlayPopover.toggle()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: state.settings.overlayEnabled ? "square.stack.3d.up.fill" : "plus.circle")
                                    .font(.system(size: 10 * textScale, weight: .semibold))
                                Text(state.settings.overlayEnabled ? "+\(state.settings.overlayScale.shortName)" : "重ね")
                                    .font(DS.Typography.caption(textScale, weight: state.settings.overlayEnabled ? .bold : .medium))
                            }
                            .padding(.horizontal, DS.Spacing.sm)
                            .frame(height: DS.ControlHeight.compact)
                            .background(
                                RoundedRectangle(cornerRadius: DS.Radius.xs)
                                    .fill(state.settings.overlayEnabled ? DS.Palette.overlayCyan.opacity(0.22) : theme.controlBackground)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                                            .stroke(state.settings.overlayEnabled ? DS.Palette.overlayCyan : theme.controlBorder, lineWidth: DS.Border.hairline)
                                    )
                            )
                            .foregroundStyle(state.settings.overlayEnabled ? (theme.isDark ? DS.Palette.overlayCyan : Color(hex: 0x055C73)) : theme.primaryText)
                        }
                        .buttonStyle(.plain)
                        .help("重ねスケール（Dual Scale）を選択")
                        .popover(isPresented: $showOverlayPopover, arrowEdge: .bottom) {
                            overlayQuickPopover
                                .preferredColorScheme(state.settings.themeMode.colorScheme)
                        }
                    }
                }
            }

            // Priority 3: Backing Groove & Keyboard Tone folded into one compact Sound Popover
            Button {
                showSoundPopover.toggle()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "waveform")
                        .font(.system(size: 10.5 * textScale, weight: .semibold))
                        .foregroundStyle(theme.accentMint)
                    Text("\(state.backingStyle.shortName) / \(state.keyboardTone.displayName)")
                        .font(DS.Typography.caption(textScale, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5 * textScale, weight: .bold))
                        .foregroundStyle(theme.secondaryText)
                }
                .padding(.horizontal, DS.Spacing.sm)
                .frame(height: DS.ControlHeight.compact)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                        .fill(theme.controlBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .stroke(theme.controlBorder, lineWidth: DS.Border.hairline)
                        )
                )
            }
            .buttonStyle(.plain)
            .fixedSize()
            .help("バッキングのグルーヴ・鍵盤音色を変更")
            .popover(isPresented: $showSoundPopover, arrowEdge: .bottom) {
                soundQuickPopover
                    .preferredColorScheme(state.settings.themeMode.colorScheme)
            }
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.md)
                .fill(theme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.md)
                        .stroke(theme.cardBorder, lineWidth: DS.Border.hairline)
                )
        )
    }

    private var soundQuickPopover: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.md) {
            Text("バッキング・サウンド設定")
                .font(DS.Typography.title(textScale, weight: .bold))
                .foregroundStyle(theme.primaryText)

            VStack(alignment: .leading, spacing: 4) {
                Text("グルーヴ（7スタイル）")
                    .font(DS.Typography.caption(textScale, weight: .semibold))
                    .foregroundStyle(theme.secondaryText)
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

            VStack(alignment: .leading, spacing: 4) {
                Text("鍵盤音色")
                    .font(DS.Typography.caption(textScale, weight: .semibold))
                    .foregroundStyle(theme.secondaryText)
                HStack(spacing: 4) {
                    ForEach(KeyboardTone.allCases) { tone in
                        let active = state.keyboardTone == tone
                        Button {
                            state.keyboardTone = tone
                        } label: {
                            Text(tone.displayName)
                                .font(DS.Typography.caption(textScale, weight: active ? .bold : .medium))
                                .frame(maxWidth: .infinity, minHeight: 24)
                                .background(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                )
                                .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Toggle("4小節目ドラムフィル＆クラッシュ", isOn: $state.drumFillEnabled)
                .toggleStyle(.checkbox)
                .font(DS.Typography.caption(textScale))
                .disabled(state.settings.rhythmMode != .drums)
        }
        .padding(DS.Spacing.md)
        .frame(width: 280)
    }

    private var overlayQuickPopover: some View {
        let recs = state.settings.selectedScale.recommendedOverlays
        return VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack {
                Toggle("スケールを重ねる（Dual Scale）", isOn: $state.settings.overlayEnabled)
                    .toggleStyle(.switch)
                    .font(DS.Typography.label(textScale, weight: .bold))
                Spacer()
            }

            Text("★ \(state.settings.selectedScale.shortName) におすすめの重ね")
                .font(DS.Typography.caption(textScale, weight: .bold))
                .foregroundStyle(theme.targetGold)

            ForEach(recs) { rec in
                let active = state.settings.overlayEnabled && state.settings.overlayScale == rec.scale
                Button {
                    if active {
                        state.settings.overlayEnabled = false
                    } else {
                        state.settings.overlayScale = rec.scale
                        state.settings.overlayEnabled = true
                    }
                } label: {
                    HStack(spacing: DS.Spacing.sm) {
                        Image(systemName: active ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(active ? DS.Palette.overlayCyan : theme.secondaryText)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(rec.scale.displayName)  (\(rec.addedDegrees))")
                                .font(DS.Typography.label(textScale, weight: .semibold))
                                .foregroundStyle(theme.primaryText)
                            Text(rec.character)
                                .font(DS.Typography.caption(textScale))
                                .foregroundStyle(theme.secondaryText)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, DS.Spacing.sm)
                    .padding(.vertical, DS.Spacing.xs)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(active ? DS.Palette.overlayCyan.opacity(0.14) : theme.controlBackground)
                    )
                }
                .buttonStyle(.plain)
            }

            Divider()

            HStack {
                Text("すべてのスケール")
                    .font(DS.Typography.caption(textScale, weight: .semibold))
                    .foregroundStyle(theme.secondaryText)
                Spacer()
                Picker("", selection: Binding(
                    get: { state.settings.overlayScale },
                    set: {
                        state.settings.overlayScale = $0
                        state.settings.overlayEnabled = true
                    }
                )) {
                    ForEach(ScaleType.allCases) { scale in
                        Text(scale.displayName).tag(scale)
                    }
                }
                .labelsHidden()
                .frame(width: 170)
            }
        }
        .padding(DS.Spacing.md)
        .frame(width: 340)
    }
}
