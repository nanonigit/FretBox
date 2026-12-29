import FretBoxCore
import SwiftUI

/// Wave G04–G11: Compact, HIG-aligned Rhythm Box Popover (Mint = Playing, Gold = Queued Next Bar).
struct RhythmBoxPopoverView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var activePattern: RhythmPattern {
        RhythmPatternLibrary.pattern(genre: state.activeRhythmGenre, variation: state.activeRhythmVariation)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            // Header: Active Pattern (Mint) + Queued Pattern (Gold) + Enable Toggle
            HStack(spacing: 8) {
                Image(systemName: "waveform.path.ecg.rectangle")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(theme.accentMint)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Rhythm Box")
                        .font(.system(size: 14, weight: .bold))
                    HStack(spacing: 6) {
                        Text("\(activePattern.genre.displayName) \(activePattern.variation.label) — \(activePattern.name)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(state.rhythmBoxConfig.isEnabled ? theme.accentMint : theme.secondaryText)
                        if let pending = state.pendingRhythmPatternChange {
                            HStack(spacing: 3) {
                                Image(systemName: "clock.arrow.circlepath")
                                Text("次小節: \(pending.genre.shortName) \(pending.variation.label)")
                                Button {
                                    state.cancelPendingRhythmPattern()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                }
                                .buttonStyle(.plain)
                            }
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(theme.targetGold)
                        }
                    }
                }
                Spacer()
                // G6-06: Open Floating Performance Panel button
                Button {
                    state.showRhythmBoxPopover = false
                    state.showRhythmPerformancePanel = true
                } label: {
                    Label("パネル", systemImage: "rectangle.on.rectangle")
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 7)
                        .frame(height: 22)
                        .background(RoundedRectangle(cornerRadius: 5).fill(theme.controlBackground).overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.controlBorder, lineWidth: 1)))
                        .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)
                .help("別ウィンドウのパフォーマンスパネルで開く")

                Toggle("ON", isOn: Binding(
                    get: { state.rhythmBoxConfig.isEnabled },
                    set: { enabled in state.setRhythmBoxEnabled(enabled) }
                ))
                .toggleStyle(.switch)
                .labelsHidden()
            }

            // 8 Genres Grid (4x2)
            VStack(alignment: .leading, spacing: 5) {
                Text("ジャンル（8種 × A/B/C = 24パターン）")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(theme.secondaryText)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 4), spacing: 5) {
                    ForEach(RhythmGenre.allCases) { genre in
                        let isActive = state.rhythmBoxConfig.isEnabled && state.activeRhythmGenre == genre
                        let isQueued = state.pendingRhythmPatternChange?.genre == genre
                        Button {
                            state.selectRhythmBoxPattern(genre: genre, variation: state.rhythmBoxConfig.variation)
                        } label: {
                            HStack(spacing: 3) {
                                if isQueued {
                                    Image(systemName: "clock.fill").font(.system(size: 8.5))
                                }
                                Text(genre.shortName)
                                    .font(.system(size: 11, weight: (isActive || isQueued) ? .bold : .medium))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 26)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(isActive ? theme.accentMint.opacity(0.22) : (isQueued ? theme.targetGold.opacity(0.22) : theme.controlBackground))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.controlBorder), lineWidth: (isActive || isQueued) ? 1.5 : 1)
                                    )
                            )
                            .foregroundStyle(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.primaryText))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Variation A / B / C (with short pattern descriptions) + Fill 1 / Fill 2
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    let targetGenre = state.pendingRhythmPatternChange?.genre ?? state.activeRhythmGenre
                    ForEach(RhythmVariation.allCases) { v in
                        let p = RhythmPatternLibrary.pattern(genre: targetGenre, variation: v)
                        let isActive = state.rhythmBoxConfig.isEnabled && state.activeRhythmVariation == v
                        let isQueued = state.pendingRhythmPatternChange?.variation == v
                        Button {
                            state.selectRhythmBoxPattern(genre: targetGenre, variation: v)
                        } label: {
                            VStack(spacing: 0) {
                                Text(v.label)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                Text(p.shortDescription)
                                    .font(.system(size: 8, weight: .medium))
                                    .lineLimit(1)
                            }
                            .frame(width: 58, height: 28)
                            .background(
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(isActive ? theme.accentMint.opacity(0.24) : (isQueued ? theme.targetGold.opacity(0.24) : theme.controlBackground))
                                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.controlBorder), lineWidth: 1.2))
                            )
                            .foregroundStyle(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.primaryText))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().frame(height: 20)

                HStack(spacing: 5) {
                    fillButton(.fill1)
                    fillButton(.fill2)
                }

                Spacer()

                // Tap Tempo + BPM
                Button {
                    state.registerTapTempo()
                } label: {
                    Text("TAP \(state.settings.bpm)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 9)
                        .frame(height: 24)
                        .background(RoundedRectangle(cornerRadius: 5).fill(theme.elevatedBackground).overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.accentMint.opacity(0.7), lineWidth: 1)))
                        .foregroundStyle(theme.accentMint)
                }
                .buttonStyle(.plain)
                .help("連続タップでBPMを設定（単調時計・外れ値除去）")
            }

            Divider()

            // Swing + Auto Fill + Count In
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Swing: \(Int((state.rhythmBoxConfig.swingAmount * 100).rounded()))%")
                            .font(.system(size: 10.5, weight: .semibold))
                        if activePattern.isTripletNative {
                            Text("3連ネイティブ")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(theme.secondaryText)
                        }
                    }
                    HStack(spacing: 4) {
                        ForEach(SwingPreset.allCases) { preset in
                            let sel = abs(state.rhythmBoxConfig.swingAmount - preset.amount) < 0.08
                            Button(preset.displayName) {
                                state.setRhythmSwing(preset.amount)
                            }
                            .buttonStyle(.bordered)
                            .tint(sel ? theme.accentMint : nil)
                            .controlSize(.mini)
                        }
                    }
                    Slider(value: Binding(
                        get: { state.rhythmBoxConfig.swingAmount },
                        set: { state.setRhythmSwing($0) }
                    ), in: 0.0...1.0)
                    .disabled(activePattern.isTripletNative)
                }
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) {
                        Text("Auto Fill").font(.system(size: 10, weight: .semibold)).foregroundStyle(theme.secondaryText)
                        Picker("", selection: Binding(
                            get: { state.rhythmBoxConfig.autoFillMode },
                            set: { state.setRhythmAutoFill($0) }
                        )) {
                            ForEach(AutoFillMode.allCases) { m in Text(m.displayName).tag(m) }
                        }
                        .labelsHidden()
                        .frame(width: 118)
                    }

                    HStack(spacing: 4) {
                        Text("Count In").font(.system(size: 10, weight: .semibold)).foregroundStyle(theme.secondaryText)
                        Picker("", selection: Binding(
                            get: { state.rhythmBoxConfig.countInMode },
                            set: { state.setRhythmCountIn($0) }
                        )) {
                            ForEach(CountInMode.allCases) { c in Text(c.displayName).tag(c) }
                        }
                        .labelsHidden()
                        .frame(width: 118)
                    }
                }
            }

            // Accompaniment Mix Preset (G10)
            VStack(alignment: .leading, spacing: 4) {
                Text("伴奏構成（各楽器音量は維持）")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(theme.secondaryText)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 3), spacing: 4) {
                    ForEach(AccompanimentMixPreset.allCases) { preset in
                        let active = state.rhythmBoxConfig.mixPreset == preset
                        Button(preset.displayName) {
                            state.applyAccompanimentMixPreset(preset)
                        }
                        .buttonStyle(.bordered)
                        .tint(active ? theme.accentMint : nil)
                        .controlSize(.mini)
                    }
                }
            }

            // Drum Volume + Transport
            HStack(spacing: 10) {
                Image(systemName: "speaker.wave.2.fill").font(.system(size: 11)).foregroundStyle(theme.secondaryText)
                Slider(value: $state.settings.rhythmVolume, in: 0...100)
                Text("\(Int(state.settings.rhythmVolume))%")
                    .font(.system(size: 10.5, design: .monospaced))
                    .frame(width: 34, alignment: .trailing)

                Button {
                    state.togglePlayback()
                } label: {
                    Label(state.isPlaying ? "停止" : "再生", systemImage: state.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 11.5, weight: .bold))
                }
                .buttonStyle(.borderedProminent)
                .tint(state.isPlaying ? DS.Palette.dangerCoral : theme.accentMint)
                .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 440)
        .background(theme.windowBackground)
    }

    private func fillButton(_ kind: FillKind) -> some View {
        let isQueued = state.rhythmFillState == .queued(kind)
        let isPlaying = state.rhythmFillState == .playing(kind)
        return Button {
            state.triggerRhythmFill(kind)
        } label: {
            Text(isPlaying ? "\(kind.displayName) ●" : (isQueued ? "\(kind.displayName) ⏱" : kind.displayName))
                .font(.system(size: 10.5, weight: .bold))
                .padding(.horizontal, 8)
                .frame(height: 24)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isPlaying ? theme.accentMint.opacity(0.28) : (isQueued ? theme.targetGold.opacity(0.26) : theme.controlBackground))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(isPlaying ? theme.accentMint : (isQueued ? theme.targetGold : theme.controlBorder), lineWidth: 1.2))
                )
                .foregroundStyle(isPlaying ? theme.accentMint : (isQueued ? theme.targetGold : theme.primaryText))
        }
        .buttonStyle(.plain)
        .disabled(!state.isPlaying)
    }
}
