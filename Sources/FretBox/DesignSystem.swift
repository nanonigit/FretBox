import SwiftUI

/// Centralized Design System tokens following Apple HIG + 4pt/8pt spatial rhythm.
enum DS {
    // MARK: - Spacing (4pt / 8pt grid)
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 6
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
    }

    // MARK: - Corner Radius
    enum Radius {
        static let xs: CGFloat = 5
        static let sm: CGFloat = 8
        static let md: CGFloat = 10
        static let lg: CGFloat = 14
        static let pill: CGFloat = 999
    }

    // MARK: - Border Width
    enum Border {
        static let hairline: CGFloat = 1
        static let regular: CGFloat = 1.5
        static let emphasis: CGFloat = 2
    }

    // MARK: - Icon Sizes
    enum Icon {
        static let sm: CGFloat = 12
        static let md: CGFloat = 14
        static let lg: CGFloat = 18
    }

    // MARK: - Control Heights
    enum ControlHeight {
        static let compact: CGFloat = 24
        static let regular: CGFloat = 28
        static let prominent: CGFloat = 34
        static let transport: CGFloat = 38
    }

    // MARK: - Animation Durations
    enum Duration {
        static let fast: Double = 0.14
        static let normal: Double = 0.20
        static let panel: Double = 0.22
    }

    // MARK: - Typography Helpers
    enum Typography {
        static func caption(_ scale: CGFloat, weight: Font.Weight = .medium) -> Font {
            .system(size: 10.5 * scale, weight: weight)
        }
        static func label(_ scale: CGFloat, weight: Font.Weight = .medium) -> Font {
            .system(size: 11.5 * scale, weight: weight)
        }
        static func body(_ scale: CGFloat, weight: Font.Weight = .regular) -> Font {
            .system(size: 12.5 * scale, weight: weight)
        }
        static func title(_ scale: CGFloat, weight: Font.Weight = .bold) -> Font {
            .system(size: 14 * scale, weight: weight)
        }
        static func chordDisplay(_ scale: CGFloat) -> Font {
            .system(size: 16 * scale, weight: .bold, design: .rounded)
        }
        static func mono(_ scale: CGFloat, size: CGFloat = 11.5, weight: Font.Weight = .semibold) -> Font {
            .system(size: size * scale, weight: weight, design: .monospaced)
        }
    }

    // MARK: - Practice Studio Color Palette (Wave A06)
    enum Palette {
        // Dark Studio Palette
        static let darkWindowBg = Color(hex: 0x101416)
        static let darkPanelBg = Color(hex: 0x181E22)
        static let darkElevatedBg = Color(hex: 0x20282D)
        static let darkControlBg = Color(hex: 0x232B30)
        static let darkFooterBg = Color(hex: 0x13181B)
        static let darkBorder = Color(hex: 0x303A40)
        static let darkControlBorder = Color(hex: 0x364046)
        static let darkPrimaryText = Color(hex: 0xECF3F2)
        static let darkSecondaryText = Color(hex: 0xA2B0B6)

        // Brand / Semantic Accents
        static let accentMint = Color(hex: 0x73E5C1)
        static let accentMintDarkText = Color(hex: 0x102E27)
        static let accentMintLightMode = Color(hex: 0x0E7C5D)
        static let targetGold = Color(hex: 0xFFCA73)
        static let targetGoldLightMode = Color(hex: 0xB86B00)
        static let dangerCoral = Color(hex: 0xE05252)
        static let overlayCyan = Color(hex: 0x4EC5E0)

        // Light Studio Palette
        static let lightWindowBg = Color(hex: 0xF3F6F6)
        static let lightPanelBg = Color(hex: 0xFFFFFF)
        static let lightElevatedBg = Color(hex: 0xEDF2F2)
        static let lightControlBg = Color(hex: 0xF7FAFA)
        static let lightFooterBg = Color(hex: 0xE6ECEC)
        static let lightBorder = Color(hex: 0xD2DCDF)
        static let lightControlBorder = Color(hex: 0xC1CFD3)
        static let lightPrimaryText = Color(hex: 0x132026)
        static let lightSecondaryText = Color(hex: 0x52636B)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
