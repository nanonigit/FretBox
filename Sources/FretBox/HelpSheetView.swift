import FretBoxCore
import SwiftUI

struct HelpSheetView: View {
    @Bindable var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("使い方・楽器切替")
                    .font(.title2.bold())
                Spacer()
                Button("閉じる") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }

            Divider()

            // Instrument Switcher
            VStack(alignment: .leading, spacing: 8) {
                Text("楽器の切替")
                    .font(.headline)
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
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selected ? Color(red: 0.16, green: 0.19, blue: 0.24) : Color(nsColor: .controlBackgroundColor))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(selected ? Color.blue : Color.black.opacity(0.2), lineWidth: selected ? 2 : 1)
                                    )
                            )
                            .foregroundStyle(selected ? .white : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text("ベースに切り替えると、低域が被らないようバッキングベースが自動でOFF・オルガンがONになります。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Legend
            VStack(alignment: .leading, spacing: 8) {
                Text("指板マーカーの見方")
                    .font(.headline)
                VStack(alignment: .leading, spacing: 6) {
                    legendRow(symbol: "■", color: .primary, text: "ルート音（キーまたはコードの基準音）")
                    legendRow(symbol: "○", color: .primary, text: "メインスケールの構成音")
                    legendRow(symbol: "●", color: Color(red: 0.90, green: 0.68, blue: 0.10), text: "コードトーン／黄色い丸（アッパーストラクチャー）")
                    legendRow(symbol: "◌", color: .blue, text: "重ねて表示しているサブスケール")
                }
            }

            // Shortcuts
            VStack(alignment: .leading, spacing: 8) {
                Text("キーボードショートカット")
                    .font(.headline)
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
            }

            Spacer()

            Divider()

            HStack {
                Button("設定を初期化", role: .destructive) {
                    state.resetToDefaults()
                }
                Spacer()
                Text("FretBox v1.0.0 (Native macOS)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(width: 480, height: 430)
    }

    private func legendRow(symbol: String, color: Color, text: String) -> some View {
        HStack(spacing: 8) {
            Text(symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 20)
            Text(text)
                .font(.system(size: 12))
        }
    }

    private func kbd(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold, design: .monospaced))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.2)))
            )
    }
}
