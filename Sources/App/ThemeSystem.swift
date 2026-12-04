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
        case .obsidian: return "Dark Black"
        case .graphite: return "Charcoal"
        case .paperLight: return "Soft White"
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
    public let accentInk: Color
    public let gridLineMajor: Color
    public let gridLineMinor: Color
    public let paperSurface: Color
    public let chessLight: Color
    public let chessDark: Color
    public let adaptiveInk: Color

    public static func forTheme(_ theme: CPHThemeMode) -> CPHPalette {
        switch theme {
        case .obsidian:
            // Dark Black — Pure Obsidian Studio (Neutral Zinc + Single Studio Blue Accent)
            return CPHPalette(
                canvasBackground: Color(hex: "#09090B"),
                surface: Color(hex: "#111114"),
                surfaceElevated: Color(hex: "#18181C"),
                sidebarBackground: Color(hex: "#0E0E11"),
                border: Color(hex: "#26262C"),
                textPrimary: Color(hex: "#F4F4F6"),
                textSecondary: Color(hex: "#A8A8B3"),
                textMuted: Color(hex: "#71717D"),
                accent: Color(hex: "#3B82F6"),
                accentInk: Color(hex: "#FFFFFF"),
                gridLineMajor: Color.white.opacity(0.09),
                gridLineMinor: Color.white.opacity(0.04),
                paperSurface: Color(hex: "#121216"),
                chessLight: Color(hex: "#232329"),
                chessDark: Color(hex: "#141418"),
                adaptiveInk: Color(hex: "#F4F4F6")
            )
        case .graphite:
            // Charcoal — Warm Matte Studio Dark (Neutral Warm Stone + Single Sand-Gold Accent)
            return CPHPalette(
                canvasBackground: Color(hex: "#1A1A19"),
                surface: Color(hex: "#222220"),
                surfaceElevated: Color(hex: "#2B2B28"),
                sidebarBackground: Color(hex: "#1E1E1C"),
                border: Color(hex: "#363632"),
                textPrimary: Color(hex: "#F2F0EC"),
                textSecondary: Color(hex: "#BEB9AF"),
                textMuted: Color(hex: "#8A857B"),
                accent: Color(hex: "#C9A46B"),
                accentInk: Color(hex: "#181613"),
                gridLineMajor: Color(hex: "#F2F0EC").opacity(0.09),
                gridLineMinor: Color(hex: "#F2F0EC").opacity(0.04),
                paperSurface: Color(hex: "#232321"),
                chessLight: Color(hex: "#34332E"),
                chessDark: Color(hex: "#22211E"),
                adaptiveInk: Color(hex: "#F2F0EC")
            )
        case .paperLight:
            // Soft White — Crisp Daylight Studio (Calm Soft Off-White + Single Cobalt Accent)
            return CPHPalette(
                canvasBackground: Color(hex: "#EAECEF"),
                surface: Color(hex: "#F6F7F9"),
                surfaceElevated: Color(hex: "#E4E7EC"),
                sidebarBackground: Color(hex: "#F2F4F7"),
                border: Color(hex: "#D0D5DD"),
                textPrimary: Color(hex: "#111827"),
                textSecondary: Color(hex: "#4B5563"),
                textMuted: Color(hex: "#6B7280"),
                accent: Color(hex: "#2563EB"),
                accentInk: Color(hex: "#FFFFFF"),
                gridLineMajor: Color(hex: "#111827").opacity(0.11),
                gridLineMinor: Color(hex: "#111827").opacity(0.045),
                paperSurface: Color(hex: "#FFFFFF"),
                chessLight: Color(hex: "#E5E7EB"),
                chessDark: Color(hex: "#CBD5E1"),
                adaptiveInk: Color(hex: "#111827")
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

    var hexString: String {
        let srgb = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let converted = cgColorValue.converted(to: srgb, intent: .defaultIntent, options: nil) ?? cgColorValue
        let comps = converted.components ?? [0.23, 0.51, 0.96, 1.0]
        let r = Int(max(0, min(255, ((comps.count > 0 ? comps[0] : 0) * 255).rounded())))
        let g = Int(max(0, min(255, ((comps.count > 1 ? comps[1] : 0) * 255).rounded())))
        let b = Int(max(0, min(255, ((comps.count > 2 ? comps[2] : 0) * 255).rounded())))
        return String(format: "#%02X%02X%02X", r, g, b)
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

public struct CPHCheckboxToggleStyle: ToggleStyle {
    public let palette: CPHPalette

    public init(palette: CPHPalette) {
        self.palette = palette
    }

    public func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(configuration.isOn ? palette.accent : palette.surfaceElevated)
                    .frame(width: 14, height: 14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .stroke(configuration.isOn ? palette.accent : palette.border, lineWidth: 1)
                    )
                    .overlay {
                        if configuration.isOn {
                            Image(systemName: "checkmark")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(palette.accentInk)
                        }
                    }

                configuration.label
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Fixed 22×22 custom color swatch button backed by macOS NSColorPanel so AppKit NSColorWell never overflows adjacent swatches.
public struct CPHCompactColorPicker: View {
    @Binding public var selection: Color
    public let helpText: String
    @State private var sessionID = UUID()

    public init(selection: Binding<Color>, helpText: String = "Pick custom color") {
        self._selection = selection
        self.helpText = helpText
    }

    public var body: some View {
        #if canImport(AppKit)
        Button {
            MacColorPanelBridge.shared.open(sessionID: sessionID, initialColor: NSColor(selection)) { chosen in
                selection = Color(nsColor: chosen)
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(
                        AngularGradient(
                            colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .pink, .red],
                            center: .center
                        )
                    )
                Circle()
                    .fill(selection)
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 1.2))
                    .shadow(color: Color.black.opacity(0.35), radius: 1)
            }
            .frame(width: 22, height: 22)
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(Color.white.opacity(0.22), lineWidth: 0.7)
            )
        }
        .buttonStyle(.plain)
        .help(helpText)
        .onDisappear {
            MacColorPanelBridge.shared.clear(sessionID: sessionID)
        }
        #else
        ColorPicker("", selection: $selection, supportsOpacity: false)
            .labelsHidden()
            .frame(width: 22, height: 22)
            .help(helpText)
        #endif
    }
}

#if canImport(AppKit)
@MainActor
private final class MacColorPanelBridge: NSObject {
    static let shared = MacColorPanelBridge()
    private var activeSessionID: UUID?
    private var onChange: ((NSColor) -> Void)?

    func open(sessionID: UUID, initialColor: NSColor, onChange: @escaping (NSColor) -> Void) {
        self.activeSessionID = sessionID
        self.onChange = nil
        let panel = NSColorPanel.shared
        panel.showsAlpha = false
        panel.isContinuous = true
        panel.setTarget(self)
        panel.setAction(#selector(colorChanged(_:)))
        panel.color = initialColor
        self.onChange = onChange
        panel.orderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func clear(sessionID: UUID) {
        guard activeSessionID == sessionID else { return }
        activeSessionID = nil
        onChange = nil
    }

    @objc private func colorChanged(_ sender: NSColorPanel) {
        guard activeSessionID != nil else { return }
        onChange?(sender.color)
    }
}
#endif
