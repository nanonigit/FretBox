import FretBoxCore
import SwiftUI

struct SettingsPanelView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var textScale: CGFloat { state.settings.textSize.scale }
    private var leftLabelWidth: CGFloat { ceil(84 * textScale) }
    private var rightLabelWidth: CGFloat { ceil(84 * textScale) }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 20) {
                leftColumn
                    .frame(minWidth: 380, maxWidth: .infinity, alignment: .leading)

                Divider()

                rightColumn
                    .frame(minWidth: 420, maxWidth: .infinity, alignment: .leading)
            }

            VStack(alignment: .leading, spacing: 14) {
                leftColumn
                    .frame(maxWidth: .infinity, alignment: .leading)

                Divider()

                rightColumn
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(theme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(theme.cardBorder, lineWidth: 1)
                )
        )
    }

    // MARK: - Left Column (Audio Mixer)

    private var leftColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Band Groove style selector (7 studio presets)
            HStack(alignment: .center, spacing: 8) {
                Text("グルーヴ")
                    .font(.system(size: 11 * textScale, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: leftLabelWidth, alignment: .leading)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(BackingStyle.allCases) { style in
                            pillButton(
                                title: style.shortName,
                                isSelected: state.backingStyle == style
                            ) {
                                state.selectBackingStyle(style)
                            }
                            .help(style.displayName)
                        }
                    }
                }
            }

            // Keyboard tone selector (Organ / Rhodes E.Piano / Jazz Piano)
            HStack(spacing: 8) {
                Text("鍵盤音色")
                    .font(.system(size: 11 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: leftLabelWidth, alignment: .leading)

                segmentedPair(
                    options: KeyboardTone.allCases,
                    selection: $state.keyboardTone,
                    label: \.displayName
                )
            }

            // Keyboard mixer row
            HStack(spacing: 8) {
                Toggle(state.keyboardTone.displayName, isOn: $state.settings.organEnabled)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12 * textScale, weight: .medium))
                    .frame(width: leftLabelWidth, alignment: .leading)

                segmentedPair(
                    options: PlayStyle.allCases,
                    selection: $state.settings.organStyle,
                    label: \.displayName
                )

                MixerFader(value: $state.settings.organVolume, isEnabled: state.settings.organEnabled)
            }

            // Bass mixer row
            HStack(spacing: 8) {
                Toggle("ベース", isOn: $state.settings.bassEnabled)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12 * textScale, weight: .medium))
                    .frame(width: leftLabelWidth, alignment: .leading)

                segmentedPair(
                    options: PlayStyle.allCases,
                    selection: $state.settings.bassStyle,
                    label: \.displayName
                )

                MixerFader(value: $state.settings.bassVolume, isEnabled: state.settings.bassEnabled)
            }

            // Rhythm mixer row
            HStack(spacing: 8) {
                Toggle("リズム", isOn: $state.settings.rhythmEnabled)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12 * textScale, weight: .medium))
                    .frame(width: leftLabelWidth, alignment: .leading)

                segmentedPair(
                    options: RhythmMode.allCases,
                    selection: $state.settings.rhythmMode,
                    label: \.displayName
                )

                MixerFader(value: $state.settings.rhythmVolume, isEnabled: state.settings.rhythmEnabled)
            }

            // Click sound & accent
            HStack(spacing: 8) {
                Text("クリックの音")
                    .font(.system(size: 11 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: leftLabelWidth, alignment: .leading)

                segmentedPair(
                    options: ClickSound.allCases,
                    selection: $state.settings.clickSound,
                    label: \.displayName
                )
                .disabled(state.settings.rhythmMode != .click)

                Toggle("1拍目にアクセント", isOn: $state.settings.accentBeatOne)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 11 * textScale))
                    .disabled(state.settings.rhythmMode != .click)
            }

            // Click / Rhythm training pattern (All beats / 2&4 backbeat / Gap 3-on 1-off)
            HStack(spacing: 8) {
                Text("拍パターン")
                    .font(.system(size: 11 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: leftLabelWidth, alignment: .leading)

                HStack(spacing: 4) {
                    ForEach(ClickPattern.allCases) { pattern in
                        pillButton(
                            title: pattern.displayName,
                            isSelected: state.clickPattern == pattern
                        ) {
                            state.clickPattern = pattern
                        }
                    }
                }
            }

            // Groove feel (Even / Shuffle) & Drum Fill toggle
            HStack(spacing: 8) {
                Text("ノリ")
                    .font(.system(size: 11 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: leftLabelWidth, alignment: .leading)

                segmentedPair(
                    options: GrooveFeel.allCases,
                    selection: $state.settings.grooveFeel,
                    label: \.displayName
                )

                Toggle("4小節目フィル＆クラッシュ", isOn: $state.drumFillEnabled)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 11 * textScale))
                    .disabled(state.settings.rhythmMode != .drums)
            }
        }
    }

    // MARK: - Right Column (Display & Fretboard Options)

    private var rightColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Display mode
            HStack(spacing: 6) {
                Text("指板の表示")
                    .font(.system(size: 11 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: rightLabelWidth, alignment: .leading)

                HStack(spacing: 4) {
                    ForEach(FretboardDisplayMode.allCases) { mode in
                        pillButton(
                            title: mode.displayName,
                            isSelected: state.settings.displayMode == mode
                        ) {
                            state.settings.displayMode = mode
                        }
                    }
                }
            }

            // Yellow circle (Superimposition) + Voicing
            HStack(spacing: 8) {
                Text("黄色い丸")
                    .font(.system(size: 11 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: rightLabelWidth, alignment: .leading)

                let isScaleOnly = state.settings.displayMode == .scaleOnly
                let options = SuperimpositionOption.availableOptions(
                    for: state.settings.progression,
                    activeBar: state.activeBar
                )
                Picker("", selection: Binding(
                    get: { state.settings.superimposition },
                    set: { newValue in
                        state.settings.superimposition = newValue
                        if state.settings.displayMode == .scaleOnly {
                            state.settings.displayMode = .both
                            state.showToast("黄色い丸を表示するため「両方表示」に切替えました")
                        }
                    }
                )) {
                    ForEach(options) { opt in
                        Text(opt.label(over: state.activeBar, preferFlat: state.settings.key.prefersFlats))
                            .tag(opt)
                    }
                }
                .labelsHidden()

                segmentedPair(
                    options: VoicingSize.allCases,
                    selection: Binding(
                        get: { state.settings.voicing },
                        set: { newValue in
                            state.settings.voicing = newValue
                            if state.settings.displayMode == .scaleOnly {
                                state.settings.displayMode = .both
                                state.showToast("黄色い丸を表示するため「両方表示」に切替えました")
                            }
                        }
                    ),
                    label: \.displayName
                )

                if isScaleOnly {
                    Text("※操作で両方表示")
                        .font(.system(size: 10 * textScale))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .opacity(state.settings.displayMode == .scaleOnly ? 0.72 : 1.0)

            // Label mode (Note name vs Degree)
            HStack(spacing: 6) {
                Text("丸の文字")
                    .font(.system(size: 11 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: rightLabelWidth, alignment: .leading)

                HStack(spacing: 4) {
                    ForEach(MarkerLabelMode.allCases) { mode in
                        pillButton(
                            title: mode.displayName,
                            isSelected: state.settings.labelMode == mode
                        ) {
                            state.settings.labelMode = mode
                        }
                    }
                }
            }

            // Fret range
            HStack(spacing: 6) {
                Text("指板の範囲")
                    .font(.system(size: 11 * textScale, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: rightLabelWidth, alignment: .leading)

                HStack(spacing: 4) {
                    ForEach(FretRangeOption.allCases) { range in
                        pillButton(
                            title: range.displayName,
                            isSelected: state.settings.fretRange == range
                        ) {
                            state.settings.fretRange = range
                        }
                    }
                }
            }
        }
    }

    // MARK: - Reusable Controls

    @ViewBuilder
    private func pillButton(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11 * textScale, weight: isSelected ? .bold : .medium))
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isSelected ? theme.controlSelectedBackground : theme.controlBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(isSelected ? theme.accentBlue : theme.controlBorder, lineWidth: isSelected ? 1.5 : 1)
                        )
                )
                .foregroundStyle(isSelected ? Color.white : theme.primaryText)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func segmentedPair<T: Identifiable & Equatable>(
        options: [T],
        selection: Binding<T>,
        label: KeyPath<T, String>
    ) -> some View {
        HStack(spacing: 2) {
            ForEach(options) { item in
                let active = selection.wrappedValue == item
                Button {
                    selection.wrappedValue = item
                } label: {
                    Text(item[keyPath: label])
                        .font(.system(size: 10.5 * textScale, weight: active ? .bold : .medium))
                        .lineLimit(1)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(active ? theme.controlSelectedBackground : theme.controlBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(theme.controlBorder, lineWidth: 1)
                                )
                        )
                        .foregroundStyle(active ? Color.white : theme.primaryText)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct MixerFader: View {
    @Binding var value: Double
    let isEnabled: Bool
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private let thumbWidth: CGFloat = 12
    private let thumbHeight: CGFloat = 20

    var body: some View {
        HStack(spacing: 8) {
            GeometryReader { geo in
                let trackWidth = max(geo.size.width - thumbWidth, 1)
                let fraction = min(max(value / 100.0, 0), 1)
                let thumbX = fraction * trackWidth

                ZStack(alignment: .leading) {
                    // Unfilled track
                    Capsule()
                        .fill(theme.faderTrackUnfilled)
                        .frame(height: 5)
                        .padding(.horizontal, thumbWidth / 2)

                    // Filled track
                    Capsule()
                        .fill(isEnabled ? theme.faderTrackFilled : theme.faderTrackUnfilled)
                        .frame(width: thumbX + thumbWidth / 2, height: 5)
                        .padding(.leading, thumbWidth / 2)

                    // Pedal-style fader knob
                    RoundedRectangle(cornerRadius: 3)
                        .fill(theme.faderThumbFill)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3)
                                .stroke(theme.faderThumbBorder, lineWidth: 1.5)
                        )
                        .overlay(
                            Rectangle()
                                .fill(theme.faderThumbBorder)
                                .frame(width: 1.5, height: 10)
                        )
                        .shadow(color: .black.opacity(0.22), radius: 1.5, y: 1)
                        .frame(width: thumbWidth, height: thumbHeight)
                        .offset(x: thumbX)
                }
                .frame(height: thumbHeight)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            guard isEnabled else { return }
                            let ratio = min(max((drag.location.x - thumbWidth / 2) / trackWidth, 0), 1)
                            value = (ratio * 100.0).rounded()
                        }
                )
            }
            .frame(height: thumbHeight)

            Text("\(Int(value.rounded()))")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(theme.secondaryText)
                .frame(width: 24, alignment: .trailing)
        }
        .opacity(isEnabled ? 1.0 : 0.42)
    }
}
