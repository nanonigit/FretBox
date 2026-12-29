import FretBoxCore
import SwiftUI

/// Region 6: Fixed Bottom Transport Bar (Play/Stop, Live Beat Dots, BPM, Quick Rhythm/Feel, Inspector Toggle).
struct TransportBarView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }

    var body: some View {
        HStack(spacing: DS.Spacing.md) {
            // Primary Play / Stop CTA
            Button {
                state.togglePlayback()
            } label: {
                HStack(spacing: DS.Spacing.xs) {
                    Image(systemName: state.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 12 * textScale, weight: .bold))
                    Text(state.isPlaying ? "停止" : "練習開始")
                        .font(.system(size: 13 * textScale, weight: .bold))
                    Text("Space")
                        .font(DS.Typography.mono(textScale, size: 9.5, weight: .semibold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.black.opacity(state.isPlaying ? 0.22 : 0.14))
                        )
                }
                .padding(.horizontal, DS.Spacing.md)
                .frame(minWidth: 152, minHeight: DS.ControlHeight.prominent)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .fill(state.isPlaying ? DS.Palette.dangerCoral : theme.controlSelectedBackground)
                )
                .foregroundStyle(state.isPlaying ? Color.white : theme.controlSelectedForeground)
            }
            .buttonStyle(.plain)

            // 4-Beat Live Pulse Dots + Counter
            HStack(spacing: DS.Spacing.xs) {
                HStack(spacing: 5) {
                    ForEach(0..<4, id: \.self) { beat in
                        let lit = state.isPlaying && state.currentBeatIndex == beat
                        Circle()
                            .fill(lit ? (beat == 0 ? theme.targetGold : theme.accentMint) : theme.controlBorder)
                            .frame(width: lit ? 10 : 8, height: lit ? 10 : 8)
                            .animation(.easeOut(duration: 0.08), value: state.currentBeatIndex)
                    }
                }
                Text(state.isPlaying && state.currentBeatIndex >= 0 ? "\(state.currentBeatIndex + 1) / 4" : "– / 4")
                    .font(DS.Typography.mono(textScale, size: 11, weight: .semibold))
                    .foregroundStyle(theme.secondaryText)
                    .frame(minWidth: 34, alignment: .leading)
            }

            Divider().frame(height: 20)

            // BPM Stepper
            HStack(spacing: DS.Spacing.xs) {
                Button {
                    state.adjustBPM(by: -5)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 10.5 * textScale, weight: .bold))
                        .frame(width: 24, height: 24)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: DS.Border.hairline))
                        )
                        .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)
                .help("テンポ -5 BPM（↓）")

                Text("\(state.settings.bpm) BPM")
                    .font(DS.Typography.mono(textScale, size: 12.5, weight: .bold))
                    .foregroundStyle(theme.primaryText)
                    .frame(minWidth: 68)

                Button {
                    state.adjustBPM(by: 5)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 10.5 * textScale, weight: .bold))
                        .frame(width: 24, height: 24)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: DS.Border.hairline))
                        )
                        .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)
                .help("テンポ +5 BPM（↑）")
            }

            Divider().frame(height: 20)

            // Quick Rhythm Mode & Feel
            HStack(spacing: 3) {
                ForEach(RhythmMode.allCases) { mode in
                    let active = state.settings.rhythmEnabled && state.settings.rhythmMode == mode
                    Button {
                        state.settings.rhythmEnabled = true
                        state.settings.rhythmMode = mode
                    } label: {
                        Text(mode.displayName)
                            .font(DS.Typography.caption(textScale, weight: active ? .bold : .medium))
                            .padding(.horizontal, DS.Spacing.sm)
                            .frame(height: 24)
                            .background(
                                RoundedRectangle(cornerRadius: DS.Radius.xs)
                                    .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                    .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(active ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline))
                            )
                            .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    state.settings.grooveFeel = (state.settings.grooveFeel == .straight) ? .shuffle : .straight
                } label: {
                    Text(state.settings.grooveFeel == .shuffle ? "ハネ" : "イーブン")
                        .font(DS.Typography.caption(textScale, weight: .semibold))
                        .padding(.horizontal, DS.Spacing.sm)
                        .frame(height: 24)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(state.settings.grooveFeel == .shuffle ? theme.targetGold.opacity(0.22) : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                                        .stroke(state.settings.grooveFeel == .shuffle ? theme.targetGold : theme.controlBorder, lineWidth: DS.Border.hairline)
                                )
                        )
                        .foregroundStyle(state.settings.grooveFeel == .shuffle ? theme.targetGold : theme.primaryText)
                }
                .buttonStyle(.plain)
                .help("ノリ（イーブン / シャッフル）を切替")

                // Wave G04 / G6-06: Compact Rhythm Box Inline Controls (zero fretboard area loss!)
                Button {
                    state.showRhythmBoxPopover.toggle()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: state.pendingRhythmPatternChange != nil ? "clock.arrow.circlepath" : "waveform.path.ecg.rectangle")
                            .font(.system(size: 10.5 * textScale, weight: .bold))
                        Text(state.rhythmBoxConfig.isEnabled
                             ? (state.pendingRhythmPatternChange.map { "\(state.activeRhythmGenre.shortName)→\($0.genre.shortName) \($0.variation.label)" }
                                ?? "\(state.activeRhythmGenre.shortName) \(state.activeRhythmVariation.label)")
                             : "Rhythm Box")
                            .font(DS.Typography.caption(textScale, weight: state.rhythmBoxConfig.isEnabled ? .bold : .semibold))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, DS.Spacing.sm)
                    .frame(height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(state.pendingRhythmPatternChange != nil
                                  ? theme.targetGold.opacity(0.24)
                                  : (state.rhythmBoxConfig.isEnabled ? theme.accentMint.opacity(0.22) : theme.controlBackground))
                            .overlay(
                                RoundedRectangle(cornerRadius: DS.Radius.xs)
                                    .stroke(state.pendingRhythmPatternChange != nil
                                            ? theme.targetGold
                                            : (state.rhythmBoxConfig.isEnabled ? theme.accentMint : theme.controlBorder),
                                            lineWidth: DS.Border.hairline)
                            )
                    )
                    .foregroundStyle(state.pendingRhythmPatternChange != nil
                                     ? theme.targetGold
                                     : (state.rhythmBoxConfig.isEnabled ? theme.accentMint : theme.primaryText))
                }
                .buttonStyle(.plain)
                .help("内蔵 Rhythm Box（8ジャンル×3バリエーション＝24パターン・Fill・Tap Tempo・Swing）")
                .popover(isPresented: $state.showRhythmBoxPopover, arrowEdge: .top) {
                    RhythmBoxPopoverView(state: state)
                        .preferredColorScheme(state.settings.themeMode.colorScheme)
                }

                // G6-06 Compact Mode Quick A/B/C & F1/F2 (shown inline when Rhythm Box is ON, zero height increase)
                if state.rhythmBoxConfig.isEnabled {
                    HStack(spacing: 2) {
                        ForEach(RhythmVariation.allCases) { v in
                            let isActive = state.activeRhythmVariation == v
                            let isQueued = state.pendingRhythmPatternChange?.variation == v
                            Button {
                                state.selectRhythmBoxPattern(genre: state.pendingRhythmPatternChange?.genre ?? state.activeRhythmGenre, variation: v)
                            } label: {
                                Text(v.label)
                                    .font(DS.Typography.mono(textScale, size: 10, weight: .bold))
                                    .frame(width: 20, height: 24)
                                    .background(
                                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                                            .fill(isActive ? theme.accentMint.opacity(0.22) : (isQueued ? theme.targetGold.opacity(0.24) : theme.controlBackground))
                                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.controlBorder), lineWidth: DS.Border.hairline))
                                    )
                                    .foregroundStyle(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.primaryText))
                            }
                            .buttonStyle(.plain)
                        }

                        ForEach(FillKind.allCases) { fk in
                            let playing = state.rhythmFillState == .playing(fk)
                            let queued = state.rhythmFillState == .queued(fk)
                            Button {
                                state.triggerRhythmFill(fk)
                            } label: {
                                Text(fk == .fill1 ? "F1" : "F2")
                                    .font(DS.Typography.mono(textScale, size: 10, weight: .bold))
                                    .frame(width: 24, height: 24)
                                    .background(
                                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                                            .fill(playing ? theme.accentMint.opacity(0.26) : (queued ? theme.targetGold.opacity(0.24) : theme.controlBackground))
                                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(playing ? theme.accentMint : (queued ? theme.targetGold : theme.controlBorder), lineWidth: DS.Border.hairline))
                                    )
                                    .foregroundStyle(playing ? theme.accentMint : (queued ? theme.targetGold : theme.primaryText))
                            }
                            .buttonStyle(.plain)
                            .disabled(!state.isPlaying)
                            .opacity(state.isPlaying ? 1.0 : 0.5)
                            .help(fk == .fill1 ? "Fill 1（次小節）" : "Fill 2（次小節）")
                        }
                    }
                }

                // G6-06 Floating Performance Panel Pop-out Button
                Button {
                    state.showRhythmPerformancePanel.toggle()
                } label: {
                    Image(systemName: "rectangle.on.rectangle")
                        .font(.system(size: 10.5 * textScale, weight: .semibold))
                        .frame(width: 24, height: 24)
                        .background(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .fill(state.showRhythmPerformancePanel ? theme.accentMint.opacity(0.22) : theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(state.showRhythmPerformancePanel ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline))
                        )
                        .foregroundStyle(state.showRhythmPerformancePanel ? theme.accentMint : theme.primaryText)
                }
                .buttonStyle(.plain)
                .help("Rhythm Box パフォーマンスパネル（別ウィンドウ・常に最前面対応）")
            }

            Spacer(minLength: 4)

            // Right: Inspector Toggle & Help
            Button {
                withAnimation(.easeInOut(duration: DS.Duration.panel)) {
                    state.showSettings.toggle()
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "sidebar.right")
                        .font(.system(size: 12 * textScale, weight: .semibold))
                    Text(state.showSettings ? "設定を閉じる" : "設定")
                        .font(DS.Typography.label(textScale, weight: .semibold))
                }
                .padding(.horizontal, DS.Spacing.md)
                .frame(height: DS.ControlHeight.regular)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                        .fill(state.showSettings ? theme.quickSelectedBackground : theme.controlBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: DS.Radius.xs)
                                .stroke(state.showSettings ? theme.accentMint : theme.controlBorder, lineWidth: DS.Border.hairline)
                        )
                )
                .foregroundStyle(state.showSettings ? theme.accentMint : theme.primaryText)
            }
            .buttonStyle(.plain)
            .help("右側設定インスペクタを開閉（⌘,）")

            Button {
                state.showHelp = true
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 14 * textScale, weight: .medium))
                    .frame(width: 28, height: DS.ControlHeight.regular)
                    .background(
                        RoundedRectangle(cornerRadius: DS.Radius.xs)
                            .fill(theme.controlBackground)
                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.xs).stroke(theme.controlBorder, lineWidth: DS.Border.hairline))
                    )
                    .foregroundStyle(theme.primaryText)
            }
            .buttonStyle(.plain)
            .help("使い方・ショートカット（⌘?）")
        }
        .padding(.horizontal, DS.Spacing.lg)
        .padding(.vertical, DS.Spacing.sm)
        .background(
            theme.footerBackground
                .overlay(alignment: .top) {
                    Divider().overlay(theme.cardBorder)
                }
        )
    }
}
