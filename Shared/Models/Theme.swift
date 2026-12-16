import SwiftUI
import UIKit

enum TypeRole {
    case title
    case value
    case label
}

struct Theme: Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var tier: AccessTier
    var unlockDays: Int
    var definition: TemplateDefinition

    static let defaultID = "sunset"

    init(template: CatalogTemplate) {
        id = template.id
        name = template.displayName
        tier = template.access.tier
        unlockDays = template.unlockDays
        definition = template.definition
    }

    var layout: TemplateLayout { definition.resolvedLayout }
    var chrome: TemplateChrome { definition.chrome }
    var colors: TemplateColors { definition.colors }

    var foreground: Color { Color(hex: colors.foreground) }
    var muted: Color { Color(hex: colors.muted) }
    var accent: Color { Color(hex: colors.accent) }
    var background: Color { Color(hex: colors.background) }
    var surface: Color { Color(hex: colors.surface ?? "#FFFFFF") }
    var onAccent: Color { Color(hex: colors.onAccent ?? "#FFFFFF") }

    var prefersLightText: Bool { Color.hexIsLight(colors.foreground) }

    var cornerRadius: CGFloat { CGFloat(chrome.cornerRadius) }

    var gradient: LinearGradient {
        guard let gradient = definition.gradient, gradient.isLinear else {
            return LinearGradient(colors: [background, background], startPoint: .top, endPoint: .bottom)
        }
        let points = ThemeGradient.points(angle: gradient.angle)
        let stops = gradient.stops.map {
            Gradient.Stop(color: Color(hex: $0.color), location: $0.position)
        }
        return LinearGradient(stops: stops, startPoint: points.start, endPoint: points.end)
    }

    func style(_ role: TypeRole) -> TypeStyle {
        switch role {
        case .title: definition.typography.title
        case .value: definition.typography.value
        case .label: definition.typography.label
        }
    }

    func color(for role: TypeRole, fallback: Color) -> Color {
        if let hex = style(role).color, !hex.isEmpty {
            return Color(hex: hex)
        }
        return fallback
    }

    static func byID(_ id: String, isPro: Bool = EntitlementStore.isPro, now: Date = .now) -> Theme {
        CatalogStore.shared.resolvedTheme(id: id, isPro: isPro, now: now)
    }

    static var sunset: Theme { byID(defaultID, isPro: true) }
}

enum ThemeGradient {
    static func points(angle: Double) -> (start: UnitPoint, end: UnitPoint) {
        let radians = angle * .pi / 180
        let dx = sin(radians)
        let dy = -cos(radians)
        let start = UnitPoint(x: 0.5 - dx * 0.5, y: 0.5 - dy * 0.5)
        let end = UnitPoint(x: 0.5 + dx * 0.5, y: 0.5 + dy * 0.5)
        return (start, end)
    }
}

extension Color {
    init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&int)
        let red: Double
        let green: Double
        let blue: Double
        let alpha: Double
        switch sanitized.count {
        case 3:
            red = Double((int >> 8) & 0xF) / 15
            green = Double((int >> 4) & 0xF) / 15
            blue = Double(int & 0xF) / 15
            alpha = 1
        case 8:
            red = Double((int >> 24) & 0xFF) / 255
            green = Double((int >> 16) & 0xFF) / 255
            blue = Double((int >> 8) & 0xFF) / 255
            alpha = Double(int & 0xFF) / 255
        default:
            red = Double((int >> 16) & 0xFF) / 255
            green = Double((int >> 8) & 0xFF) / 255
            blue = Double(int & 0xFF) / 255
            alpha = 1
        }
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    static func hexIsLight(_ hex: String) -> Bool {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&int)
        let red: Double
        let green: Double
        let blue: Double
        switch sanitized.count {
        case 3:
            red = Double((int >> 8) & 0xF) / 15
            green = Double((int >> 4) & 0xF) / 15
            blue = Double(int & 0xF) / 15
        case 8:
            red = Double((int >> 24) & 0xFF) / 255
            green = Double((int >> 16) & 0xFF) / 255
            blue = Double((int >> 8) & 0xFF) / 255
        default:
            red = Double((int >> 16) & 0xFF) / 255
            green = Double((int >> 8) & 0xFF) / 255
            blue = Double(int & 0xFF) / 255
        }
        let luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return luminance > 0.72
    }
}

extension FontWeightToken {
    var fontWeight: Font.Weight {
        switch self {
        case .light: .light
        case .regular, .unknown: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        }
    }
}

extension TypeStyle {
    func font(base: CGFloat) -> Font {
        let size = base * sizeScale
        switch fontFamily {
        case .rounded:
            return .system(size: size, weight: weight.fontWeight, design: .rounded)
        case .serif:
            return .system(size: size, weight: weight.fontWeight, design: .serif)
        case .mono:
            return .system(size: size, weight: weight.fontWeight, design: .monospaced)
        case .condensed:
            return .system(size: size, weight: weight.fontWeight, design: .default).width(.condensed)
        case .system, .unknown:
            return .system(size: size, weight: weight.fontWeight, design: .default)
        }
    }
}
