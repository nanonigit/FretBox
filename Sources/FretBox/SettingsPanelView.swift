import FretBoxCore
import SwiftUI

struct SettingsPanelView: View {
    @Bindable var state: AppState
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private var controlTextScale: CGFloat { min(state.settings.textSize.scale, 1.2) }
    private let leftLabelWidth: CGFloat = 84
    private let rightLabelWidth: CGFloat = 84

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

            // Overlay scale with recommended overlays & sound character guide
            let recs = state.settings.selectedScale.recommendedOverlays
            let recScales = Set(recs.map(\.scale))

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Toggle("スケールを重ねる", isOn: $state.settings.overlayEnabled)
                        .toggleStyle(.checkbox)
                        .font(.system(size: 11, weight: .medium))
                        .frame(width: leftLabelWidth + 24, alignment: .leading)

                    Picker("", selection: $state.settings.overlayScale) {
                        Section("★ おすすめの重ね") {
                            ForEach(recs) { rec in
                                Text("★ \(rec.scale.displayName)（\(rec.addedDegrees)）").tag(rec.scale)
                            }
                        }
                        Section("その他のスケール") {
                            ForEach(ScaleType.allCases.filter { !recScales.contains($0) }) { scale in
                                Text(scale.displayName).tag(scale)
                            }
                        }
                    }
                    .labelsHidden()
                    .disabled(!state.settings.overlayEnabled)
                }

                // 1-click recommended overlay chips
                HStack(spacing: 4) {
                    Text("★おすすめ:")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.orange)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(recs) { rec in
                                let isChosen = state.settings.overlayEnabled && state.settings.overlayScale == rec.scale
                                Button {
                                    state.settings.overlayScale = rec.scale
                                    state.settings.overlayEnabled = true
                                } label: {
                                    Text("\(rec.scale.shortName) (\(rec.addedDegrees))")
                                        .font(.system(size: 10, weight: isChosen ? .bold : .medium))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2.5)
                                        .background(
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(isChosen
                                                      ? Color(red: 0.12, green: 0.62, blue: 0.78)
                                                      : theme.controlBackground)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 4)
                                                        .stroke(isChosen
                                                                ? Color(red: 0.26, green: 0.82, blue: 0.92)
                                                                : theme.controlBorder, lineWidth: 1)
                                                )
                                        )
                                        .foregroundStyle(isChosen ? Color.white : theme.primaryText)
                                }
                                .buttonStyle(.plain)
                                .help(rec.character)
                            }
                        }
                    }
                }

                if state.settings.overlayEnabled {
                    let guide = state.settings.selectedScale.overlayGuide(for: state.settings.overlayScale)
                    Text("\(guide.addedDegrees) を追加 → \(guide.character)")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(theme.isDark ? Color(red: 0.48, green: 0.86, blue: 0.96) : Color(red: 0.05, green: 0.48, blue: 0.64))
                        .lineLimit(2)
                }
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

            // Click / Rhythm training pattern (All beats / 2&4 backbeat / Gap 3-on 1-off)
            HStack(spacing: 8) {
                Text("拍パターン")
                    .font(.system(size: 11, weight: .medium))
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

            // Groove feel (Even / Shuffle)
            HStack(spacing: 8) {
                Text("ノリ")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: leftLabelWidth, alignment: .leading)

                segmentedPair(
                    options: GrooveFeel.allCases,
                    selection: $state.settings.grooveFeel,
                    label: \.displayName
                )

                Text(state.settings.grooveFeel == .shuffle ? "ハネ（3連スウィング）" : "ストレート")
                    .font(.system(size: 10.5))
                    .foregroundStyle(theme.secondaryText)
            }
        }
    }

    // MARK: - Right Column (Progression & Display)

    private var rightColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Progression selector (2-row wrap so all 9 progressions fit cleanly)
            HStack(alignment: .top, spacing: 6) {
                Text("進行")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: rightLabelWidth, alignment: .leading)
                    .padding(.top, 4)

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 102), spacing: 4)],
                    alignment: .leading,
                    spacing: 4
                ) {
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
                .font(.system(size: 11 * controlTextScale, weight: isSelected ? .bold : .medium))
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
                        .font(.system(size: 10.5 * controlTextScale, weight: active ? .bold : .medium))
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
