import FretBoxCore
import SwiftUI

struct HelpSheetView: View {
    @Bindable var state: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }

    var body: some View {
        VStack(spacing: 0) {
            // Pinned Header
            HStack {
                Text("使い方・楽器切替")
                    .font(.title3.bold())
                    .foregroundStyle(theme.primaryText)
                Spacer()
                Button("閉じる") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            // Scrollable Body
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Instrument Switcher
                    VStack(alignment: .leading, spacing: 8) {
                        Text("楽器の切替")
                            .font(.headline)
                            .foregroundStyle(theme.primaryText)

                        HStack(spacing: 10) {
                            ForEach(Instrument.allCases) { instrument in
                                let selected = state.settings.instrument == instrument
                                Button {
                                    state.switchInstrument(instrument)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: instrument == .guitar ? "guitars" : "music.note")
                                        Text(instrument.displayName)
                                            .fontWeight(selected ? .bold : .regular)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(selected ? theme.controlSelectedBackground : theme.controlBackground)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 6)
                                                    .stroke(selected ? theme.accentBlue : theme.controlBorder, lineWidth: selected ? 2 : 1)
                                            )
                                    )
                                    .foregroundStyle(selected ? theme.controlSelectedForeground : theme.primaryText)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Text("ベースに切り替えると、低域が被らないようバッキングベースが自動でOFF・オルガンがONになります。")
                            .font(.caption)
                            .foregroundStyle(theme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    // Legend
                    VStack(alignment: .leading, spacing: 8) {
                        Text("指板マーカーの見方")
                            .font(.headline)
                            .foregroundStyle(theme.primaryText)
                        VStack(alignment: .leading, spacing: 6) {
                            legendRow(symbol: "■", color: theme.primaryText, text: "ルート音（キーまたはコードの基準音）")
                            legendRow(symbol: "○", color: theme.primaryText, text: "メインスケールの構成音")
                            legendRow(symbol: "●", color: Color(red: 0.95, green: 0.74, blue: 0.16), text: "コードトーン／黄色い丸（アッパーストラクチャー）")
                            legendRow(symbol: "◌", color: theme.accentBlue, text: "重ねて表示しているサブスケール")
                        }
                    }

                    // Shortcuts
                    VStack(alignment: .leading, spacing: 8) {
                        Text("キーボードショートカット")
                            .font(.headline)
                            .foregroundStyle(theme.primaryText)
                        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                            GridRow {
                                kbd("Space")
                                Text("再生スタート / ストップ")
                            }
                            GridRow {
                                kbd("← / →")
                                Text("最後に作った囲みを左右に1フレット移動")
                            }
                            GridRow {
                                kbd("Shift + ← / →")
                                Text("最後に作った囲みの幅を縮小 / 拡大")
                            }
                            GridRow {
                                kbd("Esc")
                                Text("設定パネルの開閉")
                            }
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(theme.primaryText)
                    }
                }
                .padding(20)
            }

            Divider()

            // Pinned Footer
            HStack {
                Button("設定を初期化", role: .destructive) {
                    state.resetToDefaults()
                }
                Spacer()
                Text("FretBox v1.0.0")
                    .font(.caption)
                    .foregroundStyle(theme.secondaryText)
                Button("完了") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 500, height: 480)
        .background(theme.windowBackground)
    }

    private func legendRow(symbol: String, color: Color, text: String) -> some View {
        HStack(spacing: 8) {
            Text(symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 20)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(theme.primaryText)
        }
    }

    private func kbd(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold, design: .monospaced))
            .foregroundStyle(theme.primaryText)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(theme.controlBackground)
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.controlBorder))
            )
    }
}
