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
        }
        .defaultSize(width: 1120, height: 740)
        .commands {
            CommandMenu("練習コントロール") {
                Button(appState.isPlaying ? "ストップ" : "スタート") {
                    appState.togglePlayback()
                }
                .keyboardShortcut(.space, modifiers: [])

                Divider()

                Button("テンポ +1") {
                    appState.adjustBPM(by: 1)
                }
                .keyboardShortcut(.upArrow, modifiers: [.command])

                Button("テンポ -1") {
                    appState.adjustBPM(by: -1)
                }
                .keyboardShortcut(.downArrow, modifiers: [.command])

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
