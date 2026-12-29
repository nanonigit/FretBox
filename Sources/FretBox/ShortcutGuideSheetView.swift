import FretBoxCore
import SwiftUI

/// Wave E02: In-app Keyboard Shortcut Catalog (`⌘/`).
struct ShortcutGuideSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }

    private var groupedCategories: [(String, [ShortcutDescriptor])] {
        let order = ["再生・練習", "テンポ・移調", "表示・集中", "ナビゲーション", "システム"]
        return order.compactMap { cat in
            let items = KeyboardCommandRouter.catalog.filter { $0.category == cat }
            return items.isEmpty ? nil : (cat, items)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "keyboard")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(theme.accentMint)
                Text("キーボードショートカット一覧")
                    .font(.system(size: 17, weight: .bold))
                Spacer()
                Button("閉じる (Esc)") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            Text("テキスト入力中・日本語IME変換中・アプリ非アクティブ時は自動で無効化され、長押しによる二重再生も防止されます。")
                .font(.system(size: 11.5))
                .foregroundStyle(theme.secondaryText)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(groupedCategories, id: \.0) { category, items in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(category)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(theme.accentMint)
                            ForEach(items) { item in
                                HStack(spacing: 12) {
                                    Text(item.keyCombo)
                                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .frame(minWidth: 128, alignment: .center)
                                        .background(
                                            RoundedRectangle(cornerRadius: 5)
                                                .fill(theme.elevatedBackground)
                                                .overlay(RoundedRectangle(cornerRadius: 5).stroke(theme.controlBorder, lineWidth: 1))
                                        )
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.title)
                                            .font(.system(size: 12.5, weight: .semibold))
                                        Text(item.detail)
                                            .font(.system(size: 11))
                                            .foregroundStyle(theme.secondaryText)
                                    }
                                    Spacer()
                                }
                            }
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(theme.cardBackground)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.cardBorder, lineWidth: 1))
                        )
                    }
                }
            }
        }
        .padding(18)
        .frame(width: 560, height: 540)
        .background(theme.windowBackground)
    }
}
