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

    // MARK: - Surfaces (Backed by DS.Palette — Wave A06)
    var windowBackground: Color {
        isDark ? DS.Palette.darkWindowBg : DS.Palette.lightWindowBg
    }

    var headerBackground: Color {
        isDark ? DS.Palette.darkFooterBg : DS.Palette.lightFooterBg
    }

    var cardBackground: Color {
        isDark ? DS.Palette.darkPanelBg : DS.Palette.lightPanelBg
    }

    var elevatedBackground: Color {
        isDark ? DS.Palette.darkElevatedBg : DS.Palette.lightElevatedBg
    }

    var controlBackground: Color {
        isDark ? DS.Palette.darkControlBg : DS.Palette.lightControlBg
    }

    var controlSelectedBackground: Color {
        isDark ? DS.Palette.accentMint : DS.Palette.accentMintLightMode
    }

    var controlSelectedForeground: Color {
        isDark ? DS.Palette.accentMintDarkText : Color.white
    }

    var quickSelectedBackground: Color {
        isDark ? DS.Palette.accentMint.opacity(0.20) : DS.Palette.accentMintLightMode.opacity(0.14)
    }

    var footerBackground: Color {
        isDark ? DS.Palette.darkFooterBg : DS.Palette.lightFooterBg
    }

    // MARK: - Text & Borders
    var primaryText: Color {
        isDark ? DS.Palette.darkPrimaryText : DS.Palette.lightPrimaryText
    }

    var secondaryText: Color {
        isDark ? DS.Palette.darkSecondaryText : DS.Palette.lightSecondaryText
    }

    var cardBorder: Color {
        isDark ? DS.Palette.darkBorder : DS.Palette.lightBorder
    }

    var controlBorder: Color {
        isDark ? DS.Palette.darkControlBorder : DS.Palette.lightControlBorder
    }

    var accentMint: Color {
        isDark ? DS.Palette.accentMint : DS.Palette.accentMintLightMode
    }

    var targetGold: Color {
        isDark ? DS.Palette.targetGold : DS.Palette.targetGoldLightMode
    }

    var accentBlue: Color {
        isDark ? DS.Palette.accentMint : DS.Palette.accentMintLightMode
    }

    // MARK: - Fretboard
    var inlayDot: Color {
        isDark ? Color(hex: 0x75838A, opacity: 0.45) : Color.black.opacity(0.14)
    }

    var nutColor: Color {
        isDark ? Color(hex: 0xDCE6E8) : Color(hex: 0x223036)
    }

    var fretWireColor: Color {
        isDark ? Color(hex: 0x546067, opacity: 0.65) : Color.black.opacity(0.24)
    }

    var stringColor: Color {
        isDark ? Color(hex: 0x68747A, opacity: 0.78) : Color.black.opacity(0.45)
    }

    // MARK: - Note Badges (Opaque fills so strings never bleed through)
    var rootFillActive: Color {
        isDark ? DS.Palette.accentMint : DS.Palette.accentMintLightMode
    }
    var rootTextActive: Color {
        isDark ? DS.Palette.accentMintDarkText : Color.white
    }
    var rootFillDimmed: Color {
        isDark ? DS.Palette.accentMint.opacity(0.32) : DS.Palette.accentMintLightMode.opacity(0.42)
    }
    var rootTextDimmed: Color {
        isDark ? DS.Palette.darkPrimaryText : Color.white
    }

    var scaleFillActive: Color {
        isDark ? Color(hex: 0x263138) : Color.white
    }
    var scaleStrokeActive: Color {
        isDark ? Color(hex: 0x9BB0BA) : Color(hex: 0x2D3C44)
    }
    var scaleTextActive: Color {
        isDark ? DS.Palette.darkPrimaryText : DS.Palette.lightPrimaryText
    }

    var scaleFillDimmed: Color {
        isDark ? Color(hex: 0x1A2227) : Color(hex: 0xF1F5F5)
    }
    var scaleStrokeDimmed: Color {
        isDark ? Color(hex: 0x45535B) : Color(hex: 0x9AABB2)
    }
    var scaleTextDimmed: Color {
        isDark ? Color(hex: 0x7A8B93) : Color(hex: 0x6A7C84)
    }

    var chordFillActive: Color {
        isDark ? Color(hex: 0xE4EBEF) : Color(hex: 0x24343D)
    }
    var chordTextActive: Color {
        isDark ? Color(hex: 0x101C22) : Color.white
    }
    var chordFillDimmed: Color {
        isDark ? Color(hex: 0x58656C) : Color(hex: 0x8FA0A8)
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
