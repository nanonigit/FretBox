import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct FretBoxApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup("FretBox") {
            ContentView(state: appState)
                .toolbar { ToolbarItem(placement: .navigation) { ProductIdentityHeader(product: .fret, japanese: true, compact: true) } }
                .onChange(of: appState.showRhythmPerformancePanel) { _, _ in
                    RhythmPerformancePanelController.shared.sync(state: appState)
                }
                .onChange(of: appState.rhythmPerformancePanelAlwaysOnTop) { _, _ in
                    RhythmPerformancePanelController.shared.sync(state: appState)
                }
                .onAppear {
                    if appState.showRhythmPerformancePanel {
                        RhythmPerformancePanelController.shared.sync(state: appState)
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1280, height: 800)
        .commands {
            CommandMenu("練習コントロール") {
                Group {
                    Button(appState.isPlaying ? "バッキング停止" : "バッキング再生") {
                        appState.executeKeyboardCommand(.togglePlayback)
                    }
                    .keyboardShortcut(.space, modifiers: [])

                    Button(appState.isPreviewingLick ? "フレーズ試聴を停止" : "フレーズを試聴") {
                        appState.executeKeyboardCommand(.toggleDemoPreview)
                    }
                    .keyboardShortcut(.space, modifiers: [.shift])

                    Button(appState.isFocusMode ? "集中モードを解除" : "演奏集中モード") {
                        appState.executeKeyboardCommand(.toggleFocusMode)
                    }
                    .keyboardShortcut("f", modifiers: [])

                    Button("ヒントレベル切替") {
                        appState.executeKeyboardCommand(.cycleHintLevel)
                    }
                    .keyboardShortcut("h", modifiers: [])

                    Button(appState.loopLickPreview ? "試聴ループをOFF" : "試聴ループをON") {
                        appState.executeKeyboardCommand(.toggleLoop)
                    }
                    .keyboardShortcut("l", modifiers: [])

                    Divider()

                    Button("前の項目 / フレーズ") {
                        appState.executeKeyboardCommand(.contextualHorizontalStep(-1))
                    }
                    .keyboardShortcut(.leftArrow, modifiers: [])

                    Button("次の項目 / フレーズ") {
                        appState.executeKeyboardCommand(.contextualHorizontalStep(1))
                    }
                    .keyboardShortcut(.rightArrow, modifiers: [])

                    Button("ポジション囲みを左へ") {
                        appState.executeKeyboardCommand(.shiftPositionBox(-1))
                    }
                    .keyboardShortcut(.leftArrow, modifiers: [.shift])

                    Button("ポジション囲みを右へ") {
                        appState.executeKeyboardCommand(.shiftPositionBox(1))
                    }
                    .keyboardShortcut(.rightArrow, modifiers: [.shift])

                    Divider()

                    Button("テンポ +5 BPM") {
                        appState.executeKeyboardCommand(.adjustBPM(5))
                    }
                    .keyboardShortcut(.upArrow, modifiers: [])

                    Button("テンポ -5 BPM") {
                        appState.executeKeyboardCommand(.adjustBPM(-5))
                    }
                    .keyboardShortcut(.downArrow, modifiers: [])

                    Button("テンポ +1 BPM") {
                        appState.executeKeyboardCommand(.adjustBPM(1))
                    }
                    .keyboardShortcut(.upArrow, modifiers: [.command])

                    Button("テンポ -1 BPM") {
                        appState.executeKeyboardCommand(.adjustBPM(-1))
                    }
                    .keyboardShortcut(.downArrow, modifiers: [.command])

                    Divider()

                    Button("キーを半音下げる") {
                        appState.executeKeyboardCommand(.transposeKey(-1))
                    }
                    .keyboardShortcut("[", modifiers: [])

                    Button("キーを半音上げる") {
                        appState.executeKeyboardCommand(.transposeKey(1))
                    }
                    .keyboardShortcut("]", modifiers: [])

                    Button("キーを4度進行送り（+5半音）") {
                        appState.executeKeyboardCommand(.transposeKey(5))
                    }
                    .keyboardShortcut("]", modifiers: [.shift])
                }
                .disabled(appState.showPhraseBrowser || appState.showRoutinePopover)

                Divider()

                Button(appState.showSettings ? "設定を閉じる" : "設定を開く") {
                    appState.executeKeyboardCommand(.toggleSettings)
                }
                .keyboardShortcut(",", modifiers: [.command])

                Button(appState.showRhythmPerformancePanel ? "Rhythm Box パネルを閉じる" : "Rhythm Box パフォーマンスパネル") {
                    appState.showRhythmPerformancePanel.toggle()
                }
                .keyboardShortcut("r", modifiers: [.command])

                Button("ショートカット一覧") {
                    appState.executeKeyboardCommand(.showShortcutGuide)
                }
                .keyboardShortcut("/", modifiers: [.command])

                Button("使い方・楽器切替") {
                    appState.showHelp = true
                }
                .keyboardShortcut("?", modifiers: [.command])

                Divider()

                Button("文字を大きく") {
                    appState.increaseTextSize()
                }
                .keyboardShortcut("+", modifiers: [.command])

                Button("文字を小さく") {
                    appState.decreaseTextSize()
                }
                .keyboardShortcut("-", modifiers: [.command])

                Button("文字サイズを標準に戻す") {
                    appState.resetTextSize()
                }
                .keyboardShortcut("0", modifiers: [.command])
            }
        }
    }
}
