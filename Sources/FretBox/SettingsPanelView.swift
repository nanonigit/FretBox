import FretBoxCore
import SwiftUI

struct SettingsPanelView: View {
    @Bindable var state: AppState

    private let leftLabelWidth: CGFloat = 78
    private let rightLabelWidth: CGFloat = 78

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            leftColumn
                .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            rightColumn
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.black.opacity(0.15), lineWidth: 1)
                )
        )
    }

    // MARK: - Left Column (Scales & Audio Mixer)

    private var leftColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Other scales picker
            HStack(spacing: 8) {
                Text("ほかのスケール")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: leftLabelWidth, alignment: .leading)

                Picker("", selection: Binding(
                    get: { state.settings.selectedScale.isPrimary ? nil : state.settings.selectedScale },
                    set: { newValue in
                        if let scale = newValue {
                            state.selectQuickScale(scale)
                        }
                    }
                )) {
                    Text("選ぶ").tag(ScaleType?.none)
                    ForEach(ScaleType.otherScales) { scale in
                        Text(scale.displayName).tag(ScaleType?.some(scale))
                    }
                }
                .labelsHidden()
            }

            // Overlay scale
            HStack(spacing: 8) {
                Toggle("スケールを重ねる", isOn: $state.settings.overlayEnabled)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 11, weight: .medium))
                    .frame(width: leftLabelWidth + 24, alignment: .leading)

                Picker("", selection: $state.settings.overlayScale) {
                    ForEach(ScaleType.allCases) { scale in
                        Text(scale.displayName).tag(scale)
                    }
                }
                .labelsHidden()
                .disabled(!state.settings.overlayEnabled)
            }

            Divider().padding(.vertical, 2)

            // Organ mixer row
            HStack(spacing: 8) {
                Toggle("オルガン", isOn: $state.settings.organEnabled)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12, weight: .medium))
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
                    .font(.system(size: 12, weight: .medium))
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
                    .font(.system(size: 12, weight: .medium))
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
                    .font(.system(size: 11, weight: .medium))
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
                    .font(.system(size: 11))
                    .disabled(state.settings.rhythmMode != .click)
            }
        }
    }

    // MARK: - Right Column (Progression & Display)

    private var rightColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Progression selector
            HStack(spacing: 6) {
                Text("進行")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: rightLabelWidth, alignment: .leading)

                HStack(spacing: 4) {
                    ForEach(ProgressionType.allCases) { prog in
                        pillButton(
                            title: prog.displayName,
                            isSelected: state.settings.progression == prog
                        ) {
                            state.settings.progression = prog
                            state.currentBarIndex = 0
                        }
                    }
                }
            }

            // Conditional: One-chord quality OR Multi-bar scale-follow & V7 override
            if !state.settings.progression.isMultiBar {
                HStack(spacing: 6) {
                    Text("コード")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: rightLabelWidth, alignment: .leading)

                    HStack(spacing: 4) {
                        ForEach(ChordQuality.allCases) { quality in
                            pillButton(
                                title: quality.symbol,
                                isSelected: state.settings.oneChordQuality == quality
                            ) {
                                state.settings.oneChordQuality = quality
                            }
                        }
                    }
                }
            } else {
                HStack(spacing: 8) {
                    Text("スケール追従")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: rightLabelWidth, alignment: .leading)

                    HStack(spacing: 4) {
                        pillButton(title: "キーのまま", isSelected: !state.settings.followChordScale) {
                            state.settings.followChordScale = false
                        }
                        pillButton(title: "コードに合わせる", isSelected: state.settings.followChordScale) {
                            state.settings.followChordScale = true
                        }
                    }
                }

                HStack(spacing: 8) {
                    Text(state.dominantBarLabel)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: rightLabelWidth, alignment: .leading)

                    Picker("", selection: $state.settings.v7Override) {
                        let defaultLabel = "\(state.settings.key.displayName(preferFlat: state.settings.key.prefersFlats)) \(state.settings.selectedScale.shortName)"
                        ForEach(V7ScaleOverride.allCases) { option in
                            Text(option.displayName(defaultLabel: defaultLabel)).tag(option)
                        }
                    }
                    .labelsHidden()
                }
            }

            // Display mode
            HStack(spacing: 6) {
                Text("指板の表示")
                    .font(.system(size: 11, weight: .medium))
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
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: rightLabelWidth, alignment: .leading)

                let options = SuperimpositionOption.availableOptions(
                    for: state.settings.progression,
                    activeBar: state.activeBar
                )
                Picker("", selection: $state.settings.superimposition) {
                    ForEach(options) { opt in
                        Text(opt.label(over: state.activeBar, preferFlat: state.settings.key.prefersFlats))
                            .tag(opt)
                    }
                }
                .labelsHidden()

                segmentedPair(
                    options: VoicingSize.allCases,
                    selection: $state.settings.voicing,
                    label: \.displayName
                )
            }

            // Label mode (Note name vs Degree)
            HStack(spacing: 6) {
                Text("丸の文字")
                    .font(.system(size: 11, weight: .medium))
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
                    .font(.system(size: 11, weight: .medium))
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
                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isSelected ? Color(red: 0.16, green: 0.19, blue: 0.24) : Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(isSelected ? Color(red: 0.14, green: 0.42, blue: 0.86) : Color.black.opacity(0.22), lineWidth: isSelected ? 1.5 : 1)
                        )
                )
                .foregroundStyle(isSelected ? Color.white : Color(red: 0.12, green: 0.14, blue: 0.18))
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
                        .font(.system(size: 10.5, weight: active ? .bold : .medium))
                        .lineLimit(1)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(active ? Color(red: 0.16, green: 0.19, blue: 0.24) : Color.white)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(Color.black.opacity(0.22), lineWidth: 1)
                                )
                        )
                        .foregroundStyle(active ? Color.white : Color(red: 0.12, green: 0.14, blue: 0.18))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct MixerFader: View {
    @Binding var value: Double
    let isEnabled: Bool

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
                        .fill(Color.black.opacity(0.16))
                        .frame(height: 5)
                        .padding(.horizontal, thumbWidth / 2)

                    // Filled track
                    Capsule()
                        .fill(isEnabled ? Color(red: 0.16, green: 0.19, blue: 0.24) : Color.black.opacity(0.25))
                        .frame(width: thumbX + thumbWidth / 2, height: 5)
                        .padding(.leading, thumbWidth / 2)

                    // Pedal-style fader knob
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3)
                                .stroke(Color(red: 0.16, green: 0.19, blue: 0.24), lineWidth: 1.5)
                        )
                        .overlay(
                            Rectangle()
                                .fill(Color(red: 0.16, green: 0.19, blue: 0.24))
                                .frame(width: 1.5, height: 10)
                        )
                        .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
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
                .foregroundStyle(Color(red: 0.35, green: 0.38, blue: 0.44))
                .frame(width: 24, alignment: .trailing)
        }
        .opacity(isEnabled ? 1.0 : 0.42)
    }
}
