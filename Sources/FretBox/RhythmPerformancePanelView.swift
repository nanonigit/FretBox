import AppKit
import FretBoxCore
import SwiftUI

/// G6-06: Draggable, always-on-top-capable floating AppKit NSPanel hosting the 1m-legible Rhythm Box Performance Panel.
/// Shares the exact same `AppState` and `BackingAudioEngine` (zero secondary engine or timer).
@MainActor
final class RhythmPerformancePanelController: NSObject, NSWindowDelegate {
    static let shared = RhythmPerformancePanelController()

    private var panel: NSPanel?
    private weak var boundState: AppState?

    func sync(state: AppState) {
        self.boundState = state
        if state.showRhythmPerformancePanel {
            show(state: state)
        } else {
            panel?.orderOut(nil)
        }
    }

    private func show(state: AppState) {
        if let existing = panel {
            existing.level = state.rhythmPerformancePanelAlwaysOnTop ? .floating : .normal
            existing.orderFront(nil)
            return
        }

        let hosting = NSHostingView(
            rootView: RhythmPerformancePanelView(state: state)
                .preferredColorScheme(state.settings.themeMode.colorScheme)
        )
        let newPanel = NSPanel(
            contentRect: NSRect(x: 120, y: 120, width: 520, height: 500),
            styleMask: [.titled, .closable, .utilityWindow, .nonactivatingPanel, .resizable],
            backing: .buffered,
            defer: false
        )
        newPanel.title = "FretBox — Rhythm Box パフォーマンスパネル"
        newPanel.isFloatingPanel = true
        newPanel.hidesOnDeactivate = false
        newPanel.isMovableByWindowBackground = true
        newPanel.minSize = NSSize(width: 460, height: 440)
        newPanel.level = state.rhythmPerformancePanelAlwaysOnTop ? .floating : .normal
        newPanel.setFrameAutosaveName("FretBoxRhythmPerformancePanelFrame.v1")
        newPanel.contentView = hosting
        newPanel.delegate = self
        newPanel.orderFront(nil)
        self.panel = newPanel
    }

    func windowWillClose(_ notification: Notification) {
        boundState?.showRhythmPerformancePanel = false
    }
}

/// G6-06: High-contrast, 1-meter-legible Rhythm Box Performance Panel (Dark & Light mode).
struct RhythmPerformancePanelView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var activePattern: RhythmPattern {
        RhythmPatternLibrary.pattern(genre: state.activeRhythmGenre, variation: state.activeRhythmVariation)
    }
    private var selectedGenreForVariations: RhythmGenre {
        state.pendingRhythmPatternChange?.genre ?? state.activeRhythmGenre
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Top Status Header
            HStack(spacing: 10) {
                Image(systemName: "waveform.path.ecg.rectangle")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(theme.accentMint)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text("\(activePattern.genre.displayName) \(activePattern.variation.label)")
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(state.rhythmBoxConfig.isEnabled ? theme.accentMint : theme.secondaryText)
                        Text(activePattern.name)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                    }
                    if let pending = state.pendingRhythmPatternChange {
                        HStack(spacing: 6) {
                            Image(systemName: "clock.arrow.circlepath")
                            Text("次小節予約: \(pending.genre.displayName) \(pending.variation.label)")
                            Button {
                                state.cancelPendingRhythmPattern()
                            } label: {
                                Text("取消")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(theme.targetGold.opacity(0.24)))
                            }
                            .buttonStyle(.plain)
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(theme.targetGold)
                    } else if state.rhythmCountInBarsRemaining > 0 {
                        Text("COUNT IN — 残り \(state.rhythmCountInBarsRemaining) 小節")
                            .font(.system(size: 12, weight: .heavy, design: .monospaced))
                            .foregroundStyle(DS.Palette.dangerCoral)
                    }
                }

                Spacer()

                // Always-On-Top Pin Toggle
                Button {
                    state.rhythmPerformancePanelAlwaysOnTop.toggle()
                } label: {
                    Image(systemName: state.rhythmPerformancePanelAlwaysOnTop ? "pin.fill" : "pin.slash")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(state.rhythmPerformancePanelAlwaysOnTop ? theme.accentMint.opacity(0.2) : theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(state.rhythmPerformancePanelAlwaysOnTop ? theme.accentMint : theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(state.rhythmPerformancePanelAlwaysOnTop ? theme.accentMint : theme.secondaryText)
                }
                .buttonStyle(.plain)
                .help("常に最前面に表示を切替")

                Toggle("Rhythm Box ON", isOn: Binding(
                    get: { state.rhythmBoxConfig.isEnabled },
                    set: { state.setRhythmBoxEnabled($0) }
                ))
                .toggleStyle(.switch)
                .labelsHidden()
            }

            // 4-Beat Live Indicator + Large TAP TEMPO + Play/Stop
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    ForEach(0..<4, id: \.self) { beat in
                        let lit = state.isPlaying && state.currentBeatIndex == beat
                        let isCountIn = state.rhythmCountInBarsRemaining > 0
                        let activeColor: Color = isCountIn ? DS.Palette.dangerCoral : (beat == 0 ? theme.targetGold : theme.accentMint)
                        Text("\(beat + 1)")
                            .font(.system(size: 16, weight: .heavy, design: .monospaced))
                            .frame(width: 38, height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(lit ? activeColor : theme.controlBackground)
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(lit ? activeColor : theme.controlBorder, lineWidth: lit ? 2 : 1))
                            )
                            .foregroundStyle(lit ? Color.black : theme.secondaryText)
                            .animation(.easeOut(duration: 0.06), value: state.currentBeatIndex)
                    }
                }

                Spacer()

                // Large Tap Tempo Pad
                Button {
                    state.registerTapTempo()
                } label: {
                    VStack(spacing: 1) {
                        Text("TAP TEMPO")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("\(state.settings.bpm) BPM")
                            .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(theme.elevatedBackground)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.accentMint, lineWidth: 1.5))
                    )
                    .foregroundStyle(theme.accentMint)
                }
                .buttonStyle(.plain)

                // Large Play / Stop
                Button {
                    state.togglePlayback()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: state.isPlaying ? "stop.fill" : "play.fill")
                        Text(state.isPlaying ? "停止" : "再生")
                    }
                    .font(.system(size: 15, weight: .heavy))
                    .padding(.horizontal, 18)
                    .frame(height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(state.isPlaying ? DS.Palette.dangerCoral : theme.controlSelectedBackground)
                    )
                    .foregroundStyle(state.isPlaying ? Color.white : theme.controlSelectedForeground)
                }
                .buttonStyle(.plain)
            }

            // 8 Genre Pads (4x2, 1m legible)
            VStack(alignment: .leading, spacing: 6) {
                Text("ジャンル")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(theme.secondaryText)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(RhythmGenre.allCases) { genre in
                        let isActive = state.rhythmBoxConfig.isEnabled && state.activeRhythmGenre == genre
                        let isQueued = state.pendingRhythmPatternChange?.genre == genre
                        Button {
                            state.selectRhythmBoxPattern(genre: genre, variation: state.rhythmBoxConfig.variation)
                        } label: {
                            HStack(spacing: 4) {
                                if isQueued {
                                    Image(systemName: "clock.fill").font(.system(size: 10))
                                }
                                Text(genre.displayName)
                                    .font(.system(size: 13.5, weight: (isActive || isQueued) ? .heavy : .semibold))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(isActive ? theme.accentMint.opacity(0.24) : (isQueued ? theme.targetGold.opacity(0.24) : theme.controlBackground))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.controlBorder), lineWidth: (isActive || isQueued) ? 2 : 1)
                                    )
                            )
                            .foregroundStyle(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.primaryText))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Variations A / B / C with Short Pattern Descriptions
            VStack(alignment: .leading, spacing: 6) {
                Text("バリエーション（\(selectedGenreForVariations.displayName)）")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(theme.secondaryText)
                HStack(spacing: 8) {
                    ForEach(RhythmVariation.allCases) { v in
                        let p = RhythmPatternLibrary.pattern(genre: selectedGenreForVariations, variation: v)
                        let isActive = state.rhythmBoxConfig.isEnabled
                            && state.activeRhythmGenre == selectedGenreForVariations
                            && state.activeRhythmVariation == v
                        let isQueued = state.pendingRhythmPatternChange?.genre == selectedGenreForVariations
                            && state.pendingRhythmPatternChange?.variation == v
                        Button {
                            state.selectRhythmBoxPattern(genre: selectedGenreForVariations, variation: v)
                        } label: {
                            VStack(spacing: 2) {
                                Text(v.label)
                                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                                Text(p.shortDescription)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(isActive ? theme.accentMint.opacity(0.24) : (isQueued ? theme.targetGold.opacity(0.24) : theme.controlBackground))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.controlBorder), lineWidth: (isActive || isQueued) ? 2 : 1)
                                    )
                            )
                            .foregroundStyle(isActive ? theme.accentMint : (isQueued ? theme.targetGold : theme.primaryText))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Large Fill 1 / Fill 2 Triggers + Cancel Queue
            HStack(spacing: 10) {
                largeFillButton(.fill1, subtitle: "2拍・自然フィル")
                largeFillButton(.fill2, subtitle: "4拍・展開フィル")
                if state.rhythmFillState.isQueued || state.pendingRhythmPatternChange != nil {
                    Button {
                        state.cancelPendingRhythmPattern()
                        state.cancelPendingRhythmFill()
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: "xmark.circle.fill").font(.system(size: 15))
                            Text("予約取消").font(.system(size: 10, weight: .bold))
                        }
                        .frame(width: 68, height: 48)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.targetGold, lineWidth: 1.5))
                        )
                        .foregroundStyle(theme.targetGold)
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            // Quick Controls: Count In, Auto Fill, Mix Preset, Drum Volume
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    Text("Count In").font(.system(size: 11, weight: .semibold)).foregroundStyle(theme.secondaryText)
                    Picker("", selection: Binding(
                        get: { state.rhythmBoxConfig.countInMode },
                        set: { state.setRhythmCountIn($0) }
                    )) {
                        ForEach(CountInMode.allCases) { c in Text(c.displayName).tag(c) }
                    }
                    .labelsHidden()
                    .frame(width: 82)
                }

                HStack(spacing: 4) {
                    Text("Auto Fill").font(.system(size: 11, weight: .semibold)).foregroundStyle(theme.secondaryText)
                    Picker("", selection: Binding(
                        get: { state.rhythmBoxConfig.autoFillMode },
                        set: { state.setRhythmAutoFill($0) }
                    )) {
                        ForEach(AutoFillMode.allCases) { m in Text(m.displayName).tag(m) }
                    }
                    .labelsHidden()
                    .frame(width: 112)
                }

                HStack(spacing: 6) {
                    Image(systemName: "speaker.wave.2.fill").font(.system(size: 11)).foregroundStyle(theme.secondaryText)
                    Slider(value: $state.settings.rhythmVolume, in: 0...100)
                    Text("\(Int(state.settings.rhythmVolume))%")
                        .font(.system(size: 11, design: .monospaced))
                        .frame(width: 34, alignment: .trailing)
                }
            }
        }
        .padding(18)
        .frame(minWidth: 460, minHeight: 440)
        .background(theme.windowBackground)
    }

    private func largeFillButton(_ kind: FillKind, subtitle: String) -> some View {
        let isQueued = state.rhythmFillState == .queued(kind)
        let isPlaying = state.rhythmFillState == .playing(kind)
        return Button {
            state.triggerRhythmFill(kind)
        } label: {
            VStack(spacing: 2) {
                Text(isPlaying ? "\(kind.displayName) ● 演奏中" : (isQueued ? "\(kind.displayName) ⏱ 予約中" : kind.displayName))
                    .font(.system(size: 14, weight: .heavy))
                Text(subtitle)
                    .font(.system(size: 10.5, weight: .medium))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isPlaying ? theme.accentMint.opacity(0.28) : (isQueued ? theme.targetGold.opacity(0.26) : theme.controlBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isPlaying ? theme.accentMint : (isQueued ? theme.targetGold : theme.controlBorder), lineWidth: (isPlaying || isQueued) ? 2 : 1)
                    )
            )
            .foregroundStyle(isPlaying ? theme.accentMint : (isQueued ? theme.targetGold : theme.primaryText))
        }
        .buttonStyle(.plain)
        .disabled(!state.isPlaying)
        .opacity(state.isPlaying ? 1.0 : 0.55)
    }
}
