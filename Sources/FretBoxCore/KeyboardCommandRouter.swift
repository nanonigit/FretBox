import Foundation

// MARK: - Wave E02: Unified Keyboard Command System (Conflict-Free + IME/Text/Repeat/Inactive Guards)

public struct KeyboardModifiers: OptionSet, Equatable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let shift   = KeyboardModifiers(rawValue: 1 << 0)
    public static let command = KeyboardModifiers(rawValue: 1 << 1)
    public static let option  = KeyboardModifiers(rawValue: 1 << 2)
    public static let control = KeyboardModifiers(rawValue: 1 << 3)
}

public enum KeyboardKeyToken: Equatable, Sendable {
    case space
    case escape
    case upArrow
    case downArrow
    case leftArrow
    case rightArrow
    case character(String) // lowercased single character
}

public struct KeyboardGuardContext: Equatable, Sendable {
    public var isAppActive: Bool
    public var isEditingText: Bool
    public var isIMEComposing: Bool
    public var isMenuOpen: Bool
    public var isKeyRepeat: Bool

    public init(
        isAppActive: Bool = true,
        isEditingText: Bool = false,
        isIMEComposing: Bool = false,
        isMenuOpen: Bool = false,
        isKeyRepeat: Bool = false
    ) {
        self.isAppActive = isAppActive
        self.isEditingText = isEditingText
        self.isIMEComposing = isIMEComposing
        self.isMenuOpen = isMenuOpen
        self.isKeyRepeat = isKeyRepeat
    }
}

public enum FretBoxCommand: Equatable, Sendable {
    case togglePlayback
    case toggleDemoPreview
    case toggleFocusMode
    case cycleHintLevel
    case toggleLoop
    case adjustBPM(Int)
    case contextualHorizontalStep(Int)
    case shiftPositionBox(Int)
    case resizePositionBox(Int)
    case transposeKey(Int)
    case escapeDismiss
    case toggleSettings
    case showShortcutGuide
    case adjustTextSize(Int) // +1, -1, 0(reset)

    /// Toggle commands MUST ignore OS key-repeat so holding a key never double-starts audio or flickers mode.
    public var ignoresKeyRepeat: Bool {
        switch self {
        case .togglePlayback, .toggleDemoPreview, .toggleFocusMode, .cycleHintLevel, .toggleLoop, .escapeDismiss, .toggleSettings, .showShortcutGuide:
            return true
        case .adjustBPM, .contextualHorizontalStep, .shiftPositionBox, .resizePositionBox, .transposeKey, .adjustTextSize:
            return false
        }
    }
}

public struct ShortcutDescriptor: Identifiable, Equatable, Sendable {
    public let id: String
    public let category: String
    public let keyCombo: String
    public let title: String
    public let detail: String
}

public enum KeyboardCommandRouter {
    /// Complete, conflict-free shortcut catalog displayed inside the app (`⌘/`).
    public static let catalog: [ShortcutDescriptor] = [
        ShortcutDescriptor(id: "play", category: "再生・練習", keyCombo: "Space", title: "バッキング再生 / 一時停止", detail: "楽器を持ったまま即座に開始・停止"),
        ShortcutDescriptor(id: "demo", category: "再生・練習", keyCombo: "Shift + Space / P", title: "お手本フレーズ試聴", detail: "選択中のTABフレーズを再生・停止"),
        ShortcutDescriptor(id: "loop", category: "再生・練習", keyCombo: "L", title: "試聴ループ切替", detail: "フレーズ試聴のリピートON/OFF"),
        ShortcutDescriptor(id: "bpm5", category: "テンポ・移調", keyCombo: "↑ / ↓", title: "BPM ±5", detail: "テンポを5 BPM刻みで調整（40〜300 BPM）"),
        ShortcutDescriptor(id: "bpm1", category: "テンポ・移調", keyCombo: "⌘ + ↑ / ↓", title: "BPM ±1", detail: "テンポを1 BPM刻みで微調整"),
        ShortcutDescriptor(id: "key1", category: "テンポ・移調", keyCombo: "[ / ]", title: "キー半音移調", detail: "キーを半音下 / 半音上へ移調"),
        ShortcutDescriptor(id: "key4", category: "テンポ・移調", keyCombo: "Shift + ]", title: "4度進行送り（+5半音）", detail: "完全4度循環で次のキーへ移動"),
        ShortcutDescriptor(id: "focus", category: "表示・集中", keyCombo: "F", title: "演奏集中モード切替", detail: "伴奏を止めずに大型Focus表示へ切替"),
        ShortcutDescriptor(id: "hint", category: "表示・集中", keyCombo: "H", title: "暗記ヒントレベル切替", detail: "Lv.1 全音 → Lv.5 完全非表示を循環"),
        ShortcutDescriptor(id: "esc", category: "表示・集中", keyCombo: "Esc", title: "集中解除 / パネルを閉じる", detail: "集中モード・シート・Inspectorを閉じる"),
        ShortcutDescriptor(id: "nav", category: "ナビゲーション", keyCombo: "← / →", title: "コンテキスト移動", detail: "フレーズ練習中は前後フレーズ、コードチェンジ中は前後小節へ移動"),
        ShortcutDescriptor(id: "pos", category: "ナビゲーション", keyCombo: "Shift + ← / →", title: "ポジション囲み移動", detail: "選択中のポジション囲みを左右へシフト"),
        ShortcutDescriptor(id: "prefs", category: "システム", keyCombo: "⌘ + ,", title: "設定（Inspector）開閉", detail: "右側設定パネルの表示切替"),
        ShortcutDescriptor(id: "guide", category: "システム", keyCombo: "⌘ + /", title: "ショートカット一覧", detail: "このキー操作一覧を表示")
    ]

    /// Routes a key event safely with strict guards for inactive app, text editing, Japanese IME composition, menu tracking, and key repeat.
    public static func route(
        key: KeyboardKeyToken,
        modifiers: KeyboardModifiers,
        context: KeyboardGuardContext
    ) -> FretBoxCommand? {
        // 1. Never fire when app is inactive or menu is tracking
        guard context.isAppActive, !context.isMenuOpen else { return nil }

        // 2. Never fire while Japanese IME has uncommitted marked text!
        guard !context.isIMEComposing else { return nil }

        // 3. While typing in a text field, only allow Escape (to dismiss) or Command-shortcuts (, / /)
        if context.isEditingText {
            if key == .escape {
                return context.isKeyRepeat ? nil : .escapeDismiss
            }
            if modifiers.contains(.command) {
                if case .character(",") = key { return context.isKeyRepeat ? nil : .toggleSettings }
                if case .character("/") = key { return context.isKeyRepeat ? nil : .showShortcutGuide }
            }
            return nil
        }

        let cmd: FretBoxCommand? = {
            switch key {
            case .space:
                return modifiers.contains(.shift) ? .toggleDemoPreview : .togglePlayback
            case .escape:
                return .escapeDismiss
            case .upArrow:
                return .adjustBPM(modifiers.contains(.command) ? 1 : 5)
            case .downArrow:
                return .adjustBPM(modifiers.contains(.command) ? -1 : -5)
            case .leftArrow:
                if modifiers.contains(.shift) { return .shiftPositionBox(-1) }
                if modifiers.contains(.option) { return .resizePositionBox(-1) }
                return .contextualHorizontalStep(-1)
            case .rightArrow:
                if modifiers.contains(.shift) { return .shiftPositionBox(1) }
                if modifiers.contains(.option) { return .resizePositionBox(1) }
                return .contextualHorizontalStep(1)
            case .character(let ch):
                if modifiers.contains(.command) {
                    switch ch {
                    case ",": return .toggleSettings
                    case "/", "?": return .showShortcutGuide
                    case "+", "=": return .adjustTextSize(1)
                    case "-": return .adjustTextSize(-1)
                    case "0": return .adjustTextSize(0)
                    default: return nil
                    }
                }
                guard !modifiers.contains(.control), !modifiers.contains(.option) else { return nil }
                switch ch {
                case "f": return .toggleFocusMode
                case "h": return .cycleHintLevel
                case "l": return .toggleLoop
                case "p": return .toggleDemoPreview
                case "[": return .transposeKey(-1)
                case "]": return modifiers.contains(.shift) ? .transposeKey(5) : .transposeKey(1)
                case "}": return .transposeKey(5)
                default: return nil
                }
            }
        }()

        guard let resolved = cmd else { return nil }
        if context.isKeyRepeat && resolved.ignoresKeyRepeat {
            return nil
        }
        return resolved
    }
}
