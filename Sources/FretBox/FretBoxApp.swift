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
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1280, height: 800)
        .commands {
            CommandMenu("練習コントロール") {
                Group {
                    Button(appState.isPlaying ? "バッキング停止" : "バッキング再生") {
                        appState.togglePlayback()
                    }
                    .keyboardShortcut(.space, modifiers: [])

                    Button(appState.isPreviewingLick ? "フレーズ試聴を停止" : "フレーズを試聴") {
                        appState.toggleCurrentLickPreview()
                    }
                    .keyboardShortcut("p", modifiers: [])

                    Button(appState.loopLickPreview ? "試聴ループをOFF" : "試聴ループをON") {
                        appState.loopLickPreview.toggle()
                    }
                    .keyboardShortcut("l", modifiers: [])

                    Divider()

                    Button("前のフレーズ") {
                        appState.stepPhrase(by: -1)
                    }
                    .keyboardShortcut(.leftArrow, modifiers: [])

                    Button("次のフレーズ") {
                        appState.stepPhrase(by: 1)
                    }
                    .keyboardShortcut(.rightArrow, modifiers: [])

                    Divider()

                    Button("テンポ +5 BPM") {
                        appState.adjustBPM(by: 5)
                    }
                    .keyboardShortcut(.upArrow, modifiers: [])

                    Button("テンポ -5 BPM") {
                        appState.adjustBPM(by: -5)
                    }
                    .keyboardShortcut(.downArrow, modifiers: [])

                    Button("テンポ +1 BPM") {
                        appState.adjustBPM(by: 1)
                    }
                    .keyboardShortcut(.upArrow, modifiers: [.command])

                    Button("テンポ -1 BPM") {
                        appState.adjustBPM(by: -1)
                    }
                    .keyboardShortcut(.downArrow, modifiers: [.command])

                    Divider()

                    Button("キーを半音下げる") {
                        appState.transposeKey(by: -1)
                    }
                    .keyboardShortcut("[", modifiers: [])

                    Button("キーを半音上げる") {
                        appState.transposeKey(by: 1)
                    }
                    .keyboardShortcut("]", modifiers: [])

                    Button("キーを4度進行送り（+5半音）") {
                        appState.transposeKey(by: 5)
                    }
                    .keyboardShortcut("]", modifiers: [.shift])
                }
                .disabled(appState.showPhraseBrowser)

                Divider()

                Button(appState.showSettings ? "設定を閉じる" : "設定を開く") {
                    appState.showSettings.toggle()
                }
                .keyboardShortcut(",", modifiers: [.command])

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
