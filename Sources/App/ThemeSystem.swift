import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

public enum CPHThemeMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case obsidian
    case graphite
    case paperLight

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .obsidian: return "Obsidian"
        case .graphite: return "Graphite"
        case .paperLight: return "Paper Light"
        }
    }

    public var isDark: Bool { self != .paperLight }
}

public struct CPHPalette: Sendable {
    public let canvasBackground: Color
    public let surface: Color
    public let surfaceElevated: Color
    public let sidebarBackground: Color
    public let border: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let textMuted: Color
    public let accent: Color
    public let gridLineMajor: Color
    public let gridLineMinor: Color
    public let paperSurface: Color
    public let chessLight: Color
    public let chessDark: Color
    public let adaptiveInk: Color

    public static func forTheme(_ theme: CPHThemeMode) -> CPHPalette {
        switch theme {
        case .obsidian:
            return CPHPalette(
                canvasBackground: Color(hex: "#000000"),
                surface: Color(hex: "#0A0D14"),
                surfaceElevated: Color(hex: "#131824"),
                sidebarBackground: Color(hex: "#07090F"),
                border: Color(hex: "#1E2638"),
                textPrimary: Color(hex: "#F8FAFC"),
                textSecondary: Color(hex: "#CBD5E1"),
                textMuted: Color(hex: "#64748B"),
                accent: Color(hex: "#155DFC"),
                gridLineMajor: Color.white.opacity(0.10),
                gridLineMinor: Color.white.opacity(0.045),
                paperSurface: Color(hex: "#0A0D14"),
                chessLight: Color(hex: "#1E293B"),
                chessDark: Color(hex: "#0F172A"),
                adaptiveInk: Color(hex: "#F8FAFC")
            )
        case .graphite:
            return CPHPalette(
                canvasBackground: Color(hex: "#111318"),
                surface: Color(hex: "#191C24"),
                surfaceElevated: Color(hex: "#232834"),
                sidebarBackground: Color(hex: "#151821"),
                border: Color(hex: "#2D3342"),
                textPrimary: Color(hex: "#F0EEE9"),
                textSecondary: Color(hex: "#CFC9BC"),
                textMuted: Color(hex: "#8A94A6"),
                accent: Color(hex: "#3B82F6"),
                gridLineMajor: Color.white.opacity(0.09),
                gridLineMinor: Color.white.opacity(0.04),
                paperSurface: Color(hex: "#161922"),
                chessLight: Color(hex: "#2A303C"),
                chessDark: Color(hex: "#1B1F28"),
                adaptiveInk: Color(hex: "#F0EEE9")
            )
        case .paperLight:
            return CPHPalette(
                canvasBackground: Color(hex: "#F1F5F9"),
                surface: Color(hex: "#FFFFFF"),
                surfaceElevated: Color(hex: "#E2E8F0"),
                sidebarBackground: Color(hex: "#F8FAFC"),
                border: Color(hex: "#CBD5E1"),
                textPrimary: Color(hex: "#0F172A"),
                textSecondary: Color(hex: "#334155"),
                textMuted: Color(hex: "#64748B"),
                accent: Color(hex: "#1D4ED8"),
                gridLineMajor: Color.black.opacity(0.10),
                gridLineMinor: Color.black.opacity(0.04),
                paperSurface: Color(hex: "#FFFFFF"),
                chessLight: Color(hex: "#E2E8F0"),
                chessDark: Color(hex: "#94A3B8"),
                adaptiveInk: Color(hex: "#0F172A")
            )
        }
    }
}

public extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b, a: UInt64
        switch cleaned.count {
        case 3:
            (r, g, b, a) = ((int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17, 255)
        case 6:
            (r, g, b, a) = (int >> 16, int >> 8 & 0xFF, int & 0xFF, 255)
        case 8:
            (r, g, b, a) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (r, g, b, a) = (59, 130, 246, 255)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }

    var cgColorValue: CGColor {
        #if canImport(UIKit)
        return UIColor(self).cgColor
        #elseif canImport(AppKit)
        return NSColor(self).cgColor
        #else
        return CGColor(red: 0.23, green: 0.51, blue: 0.96, alpha: 1.0)
        #endif
    }
}

public enum PlatformClipboard {
    public static func copy(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

public enum CPHFont {
    public static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    public static func ui(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}
