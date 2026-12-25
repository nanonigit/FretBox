import SwiftUI

enum ThemeMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "システム"
        case .light: return "ライト"
        case .dark: return "ダーク"
        }
    }

    var iconName: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var next: ThemeMode {
        switch self {
        case .system: return .dark
        case .dark: return .light
        case .light: return .system
        }
    }
}

enum TextSizeOption: String, CaseIterable, Codable, Sendable, Identifiable {
    case small
    case medium
    case large
    case extraLarge

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .small: return "小"
        case .medium: return "標準"
        case .large: return "大"
        case .extraLarge: return "特大"
        }
    }

    var scale: CGFloat {
        switch self {
        case .small: return 0.90
        case .medium: return 1.00
        case .large: return 1.18
        case .extraLarge: return 1.34
        }
    }

    var smaller: TextSizeOption {
        switch self {
        case .small: return .small
        case .medium: return .small
        case .large: return .medium
        case .extraLarge: return .large
        }
    }

    var larger: TextSizeOption {
        switch self {
        case .small: return .medium
        case .medium: return .large
        case .large: return .extraLarge
        case .extraLarge: return .extraLarge
        }
    }
}

struct AppTheme {
    let isDark: Bool

    init(colorScheme: ColorScheme) {
        self.isDark = (colorScheme == .dark)
    }

    // MARK: - Surfaces
    var windowBackground: Color {
        isDark ? Color(red: 0.08, green: 0.09, blue: 0.12) : Color(red: 0.96, green: 0.96, blue: 0.97)
    }

    var headerBackground: Color {
        isDark ? Color(red: 0.12, green: 0.14, blue: 0.18) : Color(red: 0.89, green: 0.90, blue: 0.92)
    }

    var cardBackground: Color {
        isDark ? Color(red: 0.13, green: 0.15, blue: 0.19) : Color.white
    }

    var controlBackground: Color {
        isDark ? Color(red: 0.18, green: 0.21, blue: 0.27) : Color.white
    }

    var controlSelectedBackground: Color {
        isDark ? Color(red: 0.20, green: 0.45, blue: 0.88) : Color(red: 0.16, green: 0.19, blue: 0.24)
    }

    var quickSelectedBackground: Color {
        isDark ? Color(red: 0.18, green: 0.30, blue: 0.52) : Color(red: 0.88, green: 0.91, blue: 0.96)
    }

    var footerBackground: Color {
        isDark ? Color(red: 0.06, green: 0.07, blue: 0.09) : Color(red: 0.10, green: 0.11, blue: 0.14)
    }

    // MARK: - Text & Borders
    var primaryText: Color {
        isDark ? Color(red: 0.94, green: 0.95, blue: 0.97) : Color(red: 0.12, green: 0.14, blue: 0.18)
    }

    var secondaryText: Color {
        isDark ? Color(red: 0.65, green: 0.69, blue: 0.76) : Color(red: 0.36, green: 0.39, blue: 0.44)
    }

    var cardBorder: Color {
        isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.20)
    }

    var controlBorder: Color {
        isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.22)
    }

    var accentBlue: Color {
        isDark ? Color(red: 0.32, green: 0.62, blue: 1.0) : Color(red: 0.14, green: 0.42, blue: 0.86)
    }

    // MARK: - Fretboard
    var inlayDot: Color {
        isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.08)
    }

    var nutColor: Color {
        isDark ? Color(red: 0.88, green: 0.90, blue: 0.94) : Color.black.opacity(0.85)
    }

    var fretWireColor: Color {
        isDark ? Color.white.opacity(0.20) : Color.black.opacity(0.28)
    }

    var stringColor: Color {
        isDark ? Color.white.opacity(0.42) : Color.black.opacity(0.55)
    }

    // MARK: - Note Badges (Opaque fills so strings never bleed through)
    var rootFillActive: Color {
        isDark ? Color(red: 0.95, green: 0.96, blue: 0.98) : Color(red: 0.12, green: 0.14, blue: 0.18)
    }
    var rootTextActive: Color {
        isDark ? Color(red: 0.08, green: 0.10, blue: 0.14) : Color.white
    }
    var rootFillDimmed: Color {
        isDark ? Color(red: 0.34, green: 0.38, blue: 0.45) : Color(red: 0.56, green: 0.59, blue: 0.64)
    }
    var rootTextDimmed: Color {
        isDark ? Color(red: 0.92, green: 0.94, blue: 0.97) : Color.white
    }

    var scaleFillActive: Color {
        isDark ? Color(red: 0.19, green: 0.22, blue: 0.29) : Color.white
    }
    var scaleStrokeActive: Color {
        isDark ? Color(red: 0.88, green: 0.91, blue: 0.96) : Color.black.opacity(0.85)
    }
    var scaleTextActive: Color {
        isDark ? Color.white : Color.black
    }

    var scaleFillDimmed: Color {
        isDark ? Color(red: 0.15, green: 0.17, blue: 0.22) : Color(red: 0.95, green: 0.96, blue: 0.97)
    }
    var scaleStrokeDimmed: Color {
        isDark ? Color(red: 0.44, green: 0.48, blue: 0.56) : Color(red: 0.60, green: 0.63, blue: 0.68)
    }
    var scaleTextDimmed: Color {
        isDark ? Color(red: 0.68, green: 0.72, blue: 0.79) : Color(red: 0.42, green: 0.45, blue: 0.50)
    }

    var chordFillActive: Color {
        Color(red: 0.98, green: 0.79, blue: 0.22)
    }
    var chordFillDimmed: Color {
        isDark ? Color(red: 0.45, green: 0.37, blue: 0.15) : Color(red: 0.96, green: 0.89, blue: 0.66)
    }
    var chordStrokeDimmed: Color {
        isDark ? Color(red: 0.75, green: 0.62, blue: 0.24) : Color(red: 0.72, green: 0.60, blue: 0.25)
    }
    var chordTextDimmed: Color {
        isDark ? Color(red: 0.96, green: 0.89, blue: 0.66) : Color(red: 0.42, green: 0.34, blue: 0.10)
    }

    var overlayFillActive: Color {
        isDark ? Color(red: 0.13, green: 0.24, blue: 0.40) : Color(red: 0.86, green: 0.94, blue: 1.0)
    }
    var overlayStrokeActive: Color {
        isDark ? Color(red: 0.42, green: 0.72, blue: 1.0) : Color(red: 0.16, green: 0.46, blue: 0.88)
    }
    var overlayTextActive: Color {
        isDark ? Color(red: 0.78, green: 0.90, blue: 1.0) : Color(red: 0.10, green: 0.36, blue: 0.78)
    }

    var overlayFillDimmed: Color {
        isDark ? Color(red: 0.13, green: 0.19, blue: 0.28) : Color(red: 0.91, green: 0.95, blue: 0.99)
    }
    var overlayStrokeDimmed: Color {
        isDark ? Color(red: 0.30, green: 0.50, blue: 0.76) : Color(red: 0.50, green: 0.68, blue: 0.90)
    }
    var overlayTextDimmed: Color {
        isDark ? Color(red: 0.56, green: 0.74, blue: 0.94) : Color(red: 0.34, green: 0.52, blue: 0.76)
    }

    // MARK: - Fader
    var faderTrackUnfilled: Color {
        isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.16)
    }
    var faderTrackFilled: Color {
        isDark ? Color(red: 0.32, green: 0.62, blue: 1.0) : Color(red: 0.16, green: 0.19, blue: 0.24)
    }
    var faderThumbFill: Color {
        isDark ? Color(red: 0.90, green: 0.92, blue: 0.96) : Color.white
    }
    var faderThumbBorder: Color {
        isDark ? Color(red: 0.12, green: 0.14, blue: 0.18) : Color(red: 0.16, green: 0.19, blue: 0.24)
    }
}
