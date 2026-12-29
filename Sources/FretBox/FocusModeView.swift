import AppKit
import FretBoxCore
import SwiftUI

/// Wave E01: Dedicated 1m+ legible Focus Mode with 3 specialized layouts
/// (Fretboard Focus / Chord Focus / Phrase Focus), mouse-idle auto-hide chrome,
/// native fullscreen support, Dark/Light theme, Memory Lv.5 zero-leakage, and zero audio interruption.
struct FocusModeView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var showControlsOverlay: Bool = true
    @State private var hideControlsTask: Task<Void, Never>? = nil

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var preferFlat: Bool { state.settings.key.prefersFlats }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let scale = min(max(w / 1280.0, 0.85), 1.45)

            ZStack {
                theme.windowBackground.ignoresSafeArea()

                VStack(spacing: DS.Spacing.md) {
                    // Priority-1 Top Telemetry Strip: Current Chord (48-72pt), Next Chord (32-48pt), LISTEN/PLAY/REST (32-48pt), BPM & Beat, Remaining Time
                    focusTopHeader(scale: scale)

                    // Priority-2 Main Focal Area (dynamically switches across 3 layouts without stopping audio)
                    Group {
                        switch state.focusLayout {
                        case .fretboardFocus:
                            fretboardFocusBody(scale: scale)
                        case .chordFocus:
                            chordFocusBody(scale: scale)
                        case .phraseFocus:
                            phraseFocusBody(scale: scale)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Priority-3 Compact Practice Task Banner (18-24pt)
                    focusTaskFooter(scale: scale)
                }
                .padding(.horizontal, DS.Spacing.xl)
                .padding(.vertical, DS.Spacing.lg)

                // Auto-hiding top-right floating control bar (reappears on mouse movement or keyboard)
                if showControlsOverlay {
                    VStack {
                        HStack {
                            Spacer()
                            floatingFocusToolbar
                        }
                        Spacer()
                    }
                    .padding(.top, 12)
                    .padding(.trailing, 18)
                    .transition(.opacity)
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active:
                    revealControlsTemporarily()
                case .ended:
                    break
                }
            }
            .onAppear {
                revealControlsTemporarily()
            }
            .onDisappear {
                hideControlsTask?.cancel()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("演奏集中モード: \(state.focusLayout.displayName)")
    }

    // MARK: - Top Telemetry Strip

    private func focusTopHeader(scale: CGFloat) -> some View {
        let currentChordSize = min(max(52 * scale, 48), 72)
        let nextChordSize = min(max(34 * scale, 32), 48)
        let stateBadgeSize = min(max(34 * scale, 32), 48)
        let chordName = state.activeBar.symbol(preferFlat: preferFlat)
        let nextChordName = state.nextBar.symbol(preferFlat: preferFlat)

        return HStack(alignment: .center, spacing: DS.Spacing.lg) {
            // Current Chord + Next Chord (hidden only if Memory Training hides chord progression)
            if state.practiceMode != .memoryTraining || state.memoryConfig.showChordProgression {
                HStack(alignment: .firstTextBaseline, spacing: DS.Spacing.md) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(format: "BAR %02d/%02d", state.currentBarIndex + 1, max(state.bars.count, 1)))
                            .font(.system(size: 13 * scale, weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.accentMint)
                        Text(chordName)
                            .font(.system(size: currentChordSize, weight: .black, design: .rounded))
                            .foregroundStyle(theme.accentMint)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .accessibilityLabel("現在のコード \(chordName)")
                    }

                    if state.bars.count > 1 {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 22 * scale, weight: .bold))
                            .foregroundStyle(theme.secondaryText)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("NEXT")
                                .font(.system(size: 12 * scale, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.targetGold)
                            Text(nextChordName)
                                .font(.system(size: nextChordSize, weight: .heavy, design: .rounded))
                                .foregroundStyle(theme.targetGold)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .accessibilityLabel("次のコード \(nextChordName)")
                        }
                    }
                }
            }

            // Large LISTEN / PLAY / REST badge (32-48pt)
            if state.callAndResponseEnabled {
                let phase = state.callAndResponseEngine.phase
                let color: Color = phase == .play ? theme.accentMint : (phase == .listen ? theme.targetGold : Color.blue)
                HStack(spacing: 10) {
                    Image(systemName: phase == .play ? "guitars.fill" : (phase == .listen ? "ear.fill" : "moon.zzz.fill"))
                        .font(.system(size: stateBadgeSize * 0.78, weight: .black))
                    Text(phase.badgeText)
                        .font(.system(size: stateBadgeSize, weight: .black, design: .rounded))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.md)
                        .fill(color.opacity(0.22))
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.md).stroke(color, lineWidth: 2.5))
                )
                .foregroundStyle(color)
                .accessibilityLabel("現在の練習状態 \(phase.badgeText)")
            }

            Spacer()

            // Target Note Badge (36-56pt) — REDACTED in Memory Lv.5 Blank!
            if !state.isMemoryAnswerRedacted,
               state.shouldShowTargetCueNow,
               let cand = state.currentTargetResolution.primaryCandidate {
                let targetSize = min(max(40 * scale, 36), 56)
                let noteName = cand.targetTone.pitchClass.displayName(preferFlat: preferFlat)
                VStack(alignment: .trailing, spacing: 2) {
                    Text("TARGET (\(cand.targetTone.degreeLabel))")
                        .font(.system(size: 11 * scale, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.targetGold)
                    Text(noteName)
                        .font(.system(size: targetSize, weight: .black, design: .rounded))
                        .foregroundStyle(theme.targetGold)
                        .accessibilityLabel("ターゲットノート \(noteName) \(cand.targetTone.degreeLabel)")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .fill(theme.targetGold.opacity(0.14))
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(theme.targetGold.opacity(0.75), lineWidth: 1.5))
                )
            }

            // BPM + Beat Dots + Remaining Time
            VStack(alignment: .trailing, spacing: 6) {
                HStack(spacing: 8) {
                    Text("\(state.settings.bpm) BPM")
                        .font(.system(size: 20 * scale, weight: .heavy, design: .monospaced))
                        .foregroundStyle(theme.primaryText)
                    if let runner = state.activeRoutineRunner {
                        Text("⏱ \(runner.formattedRemainingTime)")
                            .font(.system(size: 18 * scale, weight: .heavy, design: .monospaced))
                            .foregroundStyle(theme.accentMint)
                    } else if state.callAndResponseEnabled {
                        Text("残 \(state.callAndResponseEngine.barsRemainingInPhase)小節")
                            .font(.system(size: 16 * scale, weight: .bold, design: .monospaced))
                            .foregroundStyle(theme.targetGold)
                    }
                }

                // 4-Beat Live Pulse Dots
                HStack(spacing: 8) {
                    ForEach(0..<4, id: \.self) { beat in
                        let lit = state.isPlaying && state.currentBeatIndex == beat
                        Circle()
                            .fill(lit ? (beat == 0 ? theme.targetGold : theme.accentMint) : theme.controlBorder)
                            .frame(width: 12 * scale, height: 12 * scale)
                    }
                }
            }
        }
        .padding(.horizontal, DS.Spacing.lg)
        .padding(.vertical, DS.Spacing.sm)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.md)
                .fill(theme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.md).stroke(theme.cardBorder, lineWidth: 1))
        )
    }

    // MARK: - 3 Specialized Focus Layouts

    private func fretboardFocusBody(scale: CGFloat) -> some View {
        FretboardView(state: state)
            .padding(DS.Spacing.md)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.md)
                    .fill(theme.cardBackground)
                    .overlay(RoundedRectangle(cornerRadius: DS.Radius.md).stroke(theme.cardBorder, lineWidth: 1))
            )
    }

    private func chordFocusBody(scale: CGFloat) -> some View {
        let targetSize = min(max(44 * scale, 36), 56)
        let res = state.currentTargetResolution
        return VStack(spacing: DS.Spacing.md) {
            if !state.isMemoryAnswerRedacted, let cand = res.primaryCandidate {
                HStack(spacing: DS.Spacing.xl) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("次の狙い音（\(state.targetSelectionRule.displayName)）")
                            .font(.system(size: 14 * scale, weight: .bold))
                            .foregroundStyle(theme.secondaryText)
                        HStack(alignment: .firstTextBaseline, spacing: 14) {
                            Text(cand.targetTone.pitchClass.displayName(preferFlat: preferFlat))
                                .font(.system(size: targetSize, weight: .black, design: .rounded))
                                .foregroundStyle(theme.targetGold)
                            Text("\(cand.targetTone.degreeLabel)  •  \(cand.targetPosition.label)")
                                .font(.system(size: 22 * scale, weight: .bold, design: .monospaced))
                                .foregroundStyle(theme.primaryText)
                        }
                    }
                    Spacer()
                    Text(res.explanation)
                        .font(.system(size: 16 * scale, weight: .semibold))
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.trailing)
                }
                .padding(.horizontal, DS.Spacing.lg)
                .padding(.vertical, DS.Spacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.md)
                        .fill(theme.elevatedBackground)
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.md).stroke(theme.targetGold.opacity(0.6), lineWidth: 1.5))
                )
            }

            FretboardView(state: state)
                .padding(DS.Spacing.sm)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.md)
                        .fill(theme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.md).stroke(theme.cardBorder, lineWidth: 1))
                )
        }
    }

    private func phraseFocusBody(scale: CGFloat) -> some View {
        VStack(spacing: DS.Spacing.sm) {
            FretboardView(state: state)
                .padding(DS.Spacing.sm)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.md)
                        .fill(theme.cardBackground)
                        .overlay(RoundedRectangle(cornerRadius: DS.Radius.md).stroke(theme.cardBorder, lineWidth: 1))
                )

            if !state.isMemoryAnswerRedacted {
                PhraseSectionView(state: state)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "eye.slash.fill")
                        .font(.system(size: 28 * scale))
                        .foregroundStyle(theme.secondaryText)
                    Text("暗記 Lv.5（完全非表示）— 耳と指板感覚だけで演奏してみましょう")
                        .font(.system(size: 18 * scale, weight: .bold))
                        .foregroundStyle(theme.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RoundedRectangle(cornerRadius: DS.Radius.md).fill(theme.cardBackground))
            }
        }
    }

    // MARK: - Practice Task Footer (18-24pt)

    private func focusTaskFooter(scale: CGFloat) -> some View {
        let taskSize = min(max(20 * scale, 18), 24)
        let prompt = state.isMemoryAnswerRedacted
            ? "暗記 Lv.5 — 答えを見ずにコードの響きを聴いて演奏しましょう"
            : state.currentCoachingPrompt

        return HStack(spacing: DS.Spacing.md) {
            Image(systemName: state.isPlaying ? "waveform" : "pause.circle")
                .font(.system(size: 18 * scale, weight: .bold))
                .foregroundStyle(state.isPlaying ? theme.accentMint : theme.secondaryText)

            Text(prompt)
                .font(.system(size: taskSize, weight: .bold, design: .rounded))
                .foregroundStyle(theme.primaryText)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            Spacer()

            Text("Space: 再生/停止  •  F / Esc: 集中解除")
                .font(.system(size: 12 * scale, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.secondaryText)
        }
        .padding(.horizontal, DS.Spacing.lg)
        .padding(.vertical, DS.Spacing.sm)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.md)
                .fill(theme.elevatedBackground)
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.md).stroke(theme.cardBorder, lineWidth: 1))
        )
    }

    // MARK: - Auto-Hiding Floating Controls

    private var floatingFocusToolbar: some View {
        HStack(spacing: 6) {
            ForEach(FocusLayoutKind.allCases) { kind in
                let active = state.focusLayout == kind
                Button {
                    state.focusLayout = kind
                    revealControlsTemporarily()
                } label: {
                    Label(kind.displayName, systemImage: kind.icon)
                        .font(.system(size: 11.5, weight: active ? .bold : .medium))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? theme.accentMint : theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(active ? theme.controlSelectedForeground : theme.primaryText)
                }
                .buttonStyle(.plain)
            }

            Divider().frame(height: 18)

            // Wave G12: Compact Rhythm Box Quick Controls in Focus Mode (zero layout crowding)
            Button {
                state.showRhythmBoxPopover.toggle()
                revealControlsTemporarily()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "waveform.path.ecg.rectangle")
                    Text("\(state.activeRhythmGenre.shortName) \(state.activeRhythmVariation.label)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 6).fill(state.rhythmBoxConfig.isEnabled ? theme.accentMint.opacity(0.22) : theme.controlBackground))
                .foregroundStyle(state.rhythmBoxConfig.isEnabled ? theme.accentMint : theme.primaryText)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $state.showRhythmBoxPopover, arrowEdge: .bottom) {
                RhythmBoxPopoverView(state: state)
                    .preferredColorScheme(state.settings.themeMode.colorScheme)
            }

            if state.isPlaying && state.rhythmBoxConfig.isEnabled {
                Button("F1") { state.triggerRhythmFill(.fill1); revealControlsTemporarily() }
                    .buttonStyle(.bordered).controlSize(.mini)
                Button("F2") { state.triggerRhythmFill(.fill2); revealControlsTemporarily() }
                    .buttonStyle(.bordered).controlSize(.mini)
            }

            Button("TAP") { state.registerTapTempo(); revealControlsTemporarily() }
                .buttonStyle(.bordered).controlSize(.mini)

            Divider().frame(height: 18)

            Button {
                NSApp.keyWindow?.toggleFullScreen(nil)
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 12, weight: .semibold))
                    .padding(6)
            }
            .buttonStyle(.plain)
            .help("ネイティブフルスクリーン切替")

            Button {
                state.exitFocusMode()
            } label: {
                Label("通常表示", systemImage: "xmark.circle.fill")
                    .font(.system(size: 11.5, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 6).fill(theme.targetGold.opacity(0.22)))
                    .foregroundStyle(theme.targetGold)
            }
            .buttonStyle(.plain)
            .help("通常表示へ戻る (F / Esc)")
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.sm)
                .fill(theme.cardBackground.opacity(0.94))
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.sm).stroke(theme.cardBorder, lineWidth: 1))
                .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
        )
    }

    private func revealControlsTemporarily() {
        withAnimation(.easeOut(duration: 0.15)) {
            showControlsOverlay = true
        }
        hideControlsTask?.cancel()
        hideControlsTask = Task {
            try? await Task.sleep(for: .seconds(3.2))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.35)) {
                    showControlsOverlay = false
                }
            }
        }
    }
}
