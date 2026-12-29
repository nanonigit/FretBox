import FretBoxCore
import SwiftUI

struct PhraseBrowserSheet: View {
    @Bindable var state: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private enum ScopeFilter: String, CaseIterable, Identifiable {
        case all = "すべて"
        case single = "単体スケール"
        case overlay = "重ね技"
        case favorites = "★ お気に入り"
        var id: String { rawValue }
    }

    @State private var searchText: String = ""
    @State private var scope: ScopeFilter = .all
    @State private var instrumentFilter: Instrument? = nil
    @State private var genreFilter: PhraseGenre? = nil
    @State private var barFilter: Int? = nil

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }
    private let db = PhraseDatabase.shared

    private var filteredPhrases: [PhraseRecord] {
        let base: [PhraseRecord]
        switch scope {
        case .all:
            base = db.allPhrases
        case .single:
            base = db.singlePhrases
        case .overlay:
            base = db.overlayPhrases
        case .favorites:
            let favSet = Set(state.settings.favoritePhraseIDs)
            base = db.allPhrases.filter { favSet.contains($0.id) }
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return base.filter { record in
            if let inst = instrumentFilter, record.instrument != inst { return false }
            if let genre = genreFilter, record.genre != genre { return false }
            if let bars = barFilter, record.resolvedBarCount != bars { return false }
            if !query.isEmpty {
                let haystack = [
                    record.artistStyle,
                    record.title,
                    record.tipTemplate,
                    record.primaryScale.displayName,
                    record.overlayScale?.displayName ?? "",
                    record.genre.displayName,
                    record.sourceTag ?? ""
                ].joined(separator: " ").lowercased()
                return haystack.contains(query)
            }
            return true
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("フレーズ辞典（全\(db.allPhrases.count)フレーズ）")
                        .font(.title3.bold())
                        .foregroundStyle(theme.primaryText)
                    Text("単体スケール \(db.singlePhrases.count)件 ／ 重ね技ハイブリッド \(db.overlayPhrases.count)件")
                        .font(.caption)
                        .foregroundStyle(theme.secondaryText)
                }
                Spacer()
                Button("閉じる") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)

            Divider()

            // Filter Bar
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    TextField("ギタリスト・ベーシスト名、スケール、タイトルで検索…", text: $searchText)
                        .textFieldStyle(.roundedBorder)

                    Picker("", selection: $instrumentFilter) {
                        Text("ギター＋ベース").tag(Instrument?.none)
                        Text("ギターのみ").tag(Instrument?.some(.guitar))
                        Text("ベースのみ").tag(Instrument?.some(.bass))
                    }
                    .labelsHidden()
                    .frame(width: 130)
                }

                HStack(spacing: 6) {
                    ForEach(ScopeFilter.allCases) { item in
                        filterPill(title: item.rawValue, isSelected: scope == item) {
                            scope = item
                        }
                    }

                    Divider().frame(height: 16)

                    ForEach([(nil as Int?, "全小節"), (1, "1小節"), (2, "2小節"), (4, "4小節")], id: \.1) { val, label in
                        filterPill(title: label, isSelected: barFilter == val) {
                            barFilter = val
                        }
                    }

                    Spacer()

                    Text("\(filteredPhrases.count)件表示")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(theme.secondaryText)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        filterPill(title: "全ジャンル", isSelected: genreFilter == nil) {
                            genreFilter = nil
                        }
                        ForEach(PhraseGenre.allCases) { genre in
                            filterPill(title: genre.displayName, isSelected: genreFilter == genre) {
                                genreFilter = genre
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(theme.headerBackground.opacity(0.6))

            Divider()

            // Phrase List
            if filteredPhrases.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Text("条件に一致するフレーズがありません")
                        .font(.headline)
                        .foregroundStyle(theme.secondaryText)
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredPhrases) { record in
                            phraseRow(record)
                        }
                    }
                    .padding(14)
                }
            }
        }
        .frame(width: 760, height: 600)
        .background(theme.windowBackground)
        .onAppear {
            if state.openBrowserOnFavorites {
                scope = .favorites
                instrumentFilter = nil
                state.openBrowserOnFavorites = false
            } else {
                instrumentFilter = state.settings.instrument
            }
        }
    }

    @ViewBuilder
    private func phraseRow(_ record: PhraseRecord) -> some View {
        let tipItem = record.toScaleTipItem(
            root: state.settings.key,
            preferFlat: state.settings.key.prefersFlats,
            labelMode: state.settings.labelMode
        )
        let isFav = state.isFavorite(phraseID: record.id)

        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(record.instrument.shortName)
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(record.instrument == .guitar ? Color.orange.opacity(0.22) : Color.teal.opacity(0.24)))
                        .foregroundStyle(record.instrument == .guitar ? Color.orange : Color.teal)

                    Text(record.artistStyle)
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(theme.isDark ? Color(red: 0.72, green: 0.87, blue: 1.0) : theme.accentBlue)

                    Text(record.genre.displayName)
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(theme.controlBackground).overlay(Capsule().stroke(theme.controlBorder, lineWidth: 1)))
                        .foregroundStyle(theme.secondaryText)

                    Text("\(record.resolvedBarCount)小節")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(theme.accentBlue.opacity(0.18)))
                        .foregroundStyle(theme.accentBlue)

                    Text(record.difficultyStars)
                        .font(.system(size: 10))
                        .foregroundStyle(Color(red: 0.96, green: 0.76, blue: 0.16))

                    Spacer()

                    if let ov = record.overlayScale {
                        Text("\(record.primaryScale.shortName) × \(ov.shortName)")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                    } else {
                        Text(record.primaryScale.shortName)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                    }
                }

                Text(record.title)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(theme.primaryText)

                Text(tipItem.text)
                    .font(.system(size: 12))
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 6) {
                Button {
                    state.previewLick(item: tipItem)
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9))
                        Text("試聴")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .frame(width: 66)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 5).fill(theme.accentBlue))
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button {
                    state.applyPhraseRecord(record)
                } label: {
                    Text("指板に反映")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 66)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(theme.controlBackground)
                                .overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.controlBorder, lineWidth: 1))
                        )
                        .foregroundStyle(theme.primaryText)
                }
                .buttonStyle(.plain)

                Button {
                    state.toggleFavorite(phraseID: record.id)
                } label: {
                    Image(systemName: isFav ? "star.fill" : "star")
                        .font(.system(size: 13))
                        .foregroundStyle(isFav ? Color(red: 0.98, green: 0.78, blue: 0.16) : theme.secondaryText)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 7)
                .fill(theme.cardBackground)
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(theme.cardBorder, lineWidth: 1))
        )
    }

    @ViewBuilder
    private func filterPill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isSelected ? theme.controlSelectedBackground : theme.controlBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(isSelected ? theme.accentBlue : theme.controlBorder, lineWidth: 1)
                        )
                )
                .foregroundStyle(isSelected ? theme.controlSelectedForeground : theme.primaryText)
        }
        .buttonStyle(.plain)
    }
}
