import FretBoxCore
import SwiftUI

/// Wave B04 & B06: Prominent Practice Mode Bar (6 modes) + 1-Click Quick Start Popover.
struct PracticeModeBarView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        HStack(spacing: DS.Spacing.sm) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(PracticeMode.allCases) { mode in
                        let selected = state.practiceMode == mode
                        Button {
                            withAnimation(.easeInOut(duration: DS.Duration.fast)) {
                                state.switchPracticeMode(mode)
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: mode.iconName)
                                    .font(.system(size: 10.5 * textScale, weight: .semibold))
                                Text(mode.displayName)
                                    .font(DS.Typography.caption(textScale, weight: selected ? .bold : .semibold))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: DS.ControlHeight.regular)
                            .background(
                                RoundedRectangle(cornerRadius: DS.Radius.sm)
                                    .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: DS.Radius.sm)
                                            .stroke(selected ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline)
                                    )
                            )
                            .foregroundStyle(selected ? theme.controlSelectedForeground : theme.primaryText)
                        }
                        .buttonStyle(.plain)
                        .help(mode.summary)
                    }
                }
            }

            Spacer(minLength: 4)

            // Wave F01: Local Practice History Dashboard Button
            Button {
                state.showHistoryDashboard = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chart.bar.doc.horizontal")
                        .font(.system(size: 10.5 * textScale, weight: .semibold))
                        .foregroundStyle(theme.secondaryText)
                    Text("履歴")
                        .font(DS.Typography.caption(textScale, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                }
                .padding(.horizontal, 8)
                .frame(height: DS.ControlHeight.regular)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .fill(theme.controlBackground)
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(theme.controlBorder, lineWidth: DS.Border.hairline))
                )
            }
            .buttonStyle(.plain)
            .fixedSize()
            .help("ローカル練習履歴・カレンダー・12キー制覇・バックアップ")

            // Wave E01: Focus Mode Toggle Button
            Button {
                state.toggleFocusMode()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 10.5 * textScale, weight: .semibold))
                        .foregroundStyle(theme.accentMint)
                    Text("集中表示")
                        .font(DS.Typography.caption(textScale, weight: .semibold))
                        .foregroundStyle(theme.primaryText)
                }
                .padding(.horizontal, 9)
                .frame(height: DS.ControlHeight.regular)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .fill(theme.controlBackground)
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(theme.controlBorder, lineWidth: DS.Border.hairline))
                )
            }
            .buttonStyle(.plain)
            .fixedSize()
            .help("演奏集中モードへ切替（ショートカット: F / 解除: Esc）")

            // Wave D10 / D07 / D08: Practice Routines & Auto-Step Popover
            Button {
                state.showRoutinePopover.toggle()
            } label: {
                let active = state.activeRoutineRunner != nil || state.autoDifficultyConfig.isEnabled
                HStack(spacing: 4) {
                    Image(systemName: "list.bullet.clipboard")
                        .font(.system(size: 10.5 * textScale, weight: .semibold))
                        .foregroundStyle(active ? theme.accentMint : theme.secondaryText)
                    Text(state.activeRoutineRunner != nil ? "メニュー実施中" : "練習メニュー")
                        .font(DS.Typography.caption(textScale, weight: active ? .bold : .semibold))
                        .foregroundStyle(active ? theme.accentMint : theme.primaryText)
                }
                .padding(.horizontal, 9)
                .frame(height: DS.ControlHeight.regular)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .fill(active ? theme.quickSelectedBackground : theme.controlBackground)
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(active ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline))
                )
            }
            .buttonStyle(.plain)
            .fixedSize()
            .help("5分/15分/30分 練習メニュー・自動難易度・12キー循環")
            .popover(isPresented: $state.showRoutinePopover, arrowEdge: .bottom) {
                PracticeRoutinePopoverView(state: state)
                    .preferredColorScheme(state.settings.themeMode.colorScheme)
            }

            // Quick Start Trigger (Wave B03 / B06 — non-blocking popover, never forces a modal on startup)
            Button {
                state.showQuickStartPopover.toggle()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 10.5 * textScale, weight: .bold))
                        .foregroundStyle(theme.targetGold)
                    Text("Quick Start")
                        .font(DS.Typography.caption(textScale, weight: .bold))
                        .foregroundStyle(theme.primaryText)
                }
                .padding(.horizontal, 10)
                .frame(height: DS.ControlHeight.regular)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .fill(theme.targetGold.opacity(theme.isDark ? 0.16 : 0.14))
                        .overlay(
                            RoundedRectangle(cornerRadius: DS.Radius.sm)
                                .stroke(theme.targetGold.opacity(0.65), lineWidth: DS.Border.hairline)
                        )
                )
            }
            .buttonStyle(.plain)
            .fixedSize()
            .help("1クリックでおすすめ練習プリセットを開始")
            .popover(isPresented: $state.showQuickStartPopover, arrowEdge: .bottom) {
                quickStartPopover
                    .preferredColorScheme(state.settings.themeMode.colorScheme)
            }
        }
    }

    // MARK: - Quick Start Popover (B03 / B06)

    private var quickStartPopover: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.md) {
            HStack {
                Image(systemName: "bolt.fill")
                    .foregroundStyle(theme.targetGold)
                Text("Quick Start — 1クリック練習開始")
                    .font(DS.Typography.title(textScale, weight: .bold))
                    .foregroundStyle(theme.primaryText)
                Spacer()
            }

            // Resume previous session immediately
            Button {
                state.showQuickStartPopover = false
                if !state.isPlaying {
                    state.togglePlayback()
                }
            } label: {
                HStack(spacing: DS.Spacing.sm) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 18 * textScale))
                        .foregroundStyle(theme.controlSelectedForeground)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("前回の練習をそのまま再開")
                            .font(DS.Typography.label(textScale, weight: .bold))
                            .foregroundStyle(theme.controlSelectedForeground)
                        Text("\(state.settings.key.displayName(preferFlat: false)) \(state.settings.selectedScale.shortName) ・ \(state.settings.bpm) BPM ・ \(state.practiceMode.displayName)")
                            .font(DS.Typography.caption(textScale))
                            .foregroundStyle(theme.controlSelectedForeground.opacity(0.82))
                    }
                    Spacer()
                    Text("Space")
                        .font(DS.Typography.mono(textScale, size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.16)))
                        .foregroundStyle(theme.controlSelectedForeground)
                }
                .padding(.horizontal, DS.Spacing.md)
                .padding(.vertical, DS.Spacing.sm)
                .background(RoundedRectangle(cornerRadius: DS.Radius.sm).fill(theme.controlSelectedBackground))
            }
            .buttonStyle(.plain)

            Divider()

            Text("おすすめ練習プリセット（クリックですぐ開始）")
                .font(DS.Typography.caption(textScale, weight: .bold))
                .foregroundStyle(theme.secondaryText)

            VStack(spacing: DS.Spacing.xs) {
                ForEach(PracticePreset.allPresets) { preset in
                    let isLast = state.lastPresetID == preset.id
                    Button {
                        state.applyQuickStartPreset(preset, startPlayback: true)
                    } label: {
                        HStack(spacing: DS.Spacing.sm) {
                            Image(systemName: preset.mode.iconName)
                                .font(.system(size: 12 * textScale, weight: .semibold))
                                .foregroundStyle(theme.accentMint)
                                .frame(width: 20)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(preset.title)
                                    .font(DS.Typography.label(textScale, weight: .bold))
                                    .foregroundStyle(theme.primaryText)
                                Text(preset.subtitle)
                                    .font(DS.Typography.caption(textScale))
                                    .foregroundStyle(theme.secondaryText)
                            }

                            Spacer()

                            if isLast {
                                Text("前回")
                                    .font(.system(size: 9.5 * textScale, weight: .bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(theme.accentMint.opacity(0.20)))
                                    .foregroundStyle(theme.accentMint)
                            }

                            Image(systemName: "play.fill")
                                .font(.system(size: 10 * textScale))
                                .foregroundStyle(theme.accentMint)
                        }
                        .padding(.horizontal, DS.Spacing.sm)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .stroke(isLast ? theme.accentMint.opacity(0.6) : theme.controlBorder, lineWidth: DS.Border.hairline)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(DS.Spacing.md)
        .frame(width: 390)
    }
}
