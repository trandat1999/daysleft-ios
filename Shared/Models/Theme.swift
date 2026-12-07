import SwiftUI

enum NumberStyle: String, Sendable {
    case minimal
    case sunset
    case polaroid
    case poster
    case progress
    case calendar
    case neon
}

enum ThemeFont: String, Sendable {
    case rounded
    case serif
    case `default`

    var design: Font.Design {
        switch self {
        case .rounded: .rounded
        case .serif: .serif
        case .default: .default
        }
    }
}

struct Theme: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let isPremium: Bool
    let backgroundHexes: [String]
    let primaryHex: String
    let secondaryHex: String
    let accentHex: String
    let numberStyle: NumberStyle
    let font: ThemeFont
    let prefersLightText: Bool

    var primary: Color { Color(hex: primaryHex) }
    var secondary: Color { Color(hex: secondaryHex) }
    var accent: Color { Color(hex: accentHex) }

    var gradient: LinearGradient {
        LinearGradient(
            colors: backgroundHexes.map { Color(hex: $0) },
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static let defaultID = "sunset"

    static let minimalLight = Theme(
        id: "minimal-light",
        name: String(localized: "Minimal Light"),
        isPremium: false,
        backgroundHexes: ["F7F4EF", "EFE8DE"],
        primaryHex: "1C1917",
        secondaryHex: "78716C",
        accentHex: "1C1917",
        numberStyle: .minimal,
        font: .rounded,
        prefersLightText: false
    )

    static let minimalDark = Theme(
        id: "minimal-dark",
        name: String(localized: "Minimal Dark"),
        isPremium: false,
        backgroundHexes: ["161616", "0E0E0E"],
        primaryHex: "F5F5F4",
        secondaryHex: "A8A29E",
        accentHex: "F5F5F4",
        numberStyle: .minimal,
        font: .rounded,
        prefersLightText: true
    )

    static let sunset = Theme(
        id: "sunset",
        name: String(localized: "Sunset"),
        isPremium: false,
        backgroundHexes: ["FF8A5B", "E85D75", "7C3AED"],
        primaryHex: "FFFFFF",
        secondaryHex: "FFE8DC",
        accentHex: "FFFFFF",
        numberStyle: .sunset,
        font: .rounded,
        prefersLightText: true
    )

    static let polaroid = Theme(
        id: "polaroid",
        name: String(localized: "Polaroid"),
        isPremium: true,
        backgroundHexes: ["F3EEE6", "E7DFD2"],
        primaryHex: "1C1917",
        secondaryHex: "78716C",
        accentHex: "1C1917",
        numberStyle: .polaroid,
        font: .serif,
        prefersLightText: false
    )

    static let poster = Theme(
        id: "poster",
        name: String(localized: "Poster"),
        isPremium: true,
        backgroundHexes: ["111111", "1A1A1A"],
        primaryHex: "F6F1E4",
        secondaryHex: "E7D7B8",
        accentHex: "FF3B30",
        numberStyle: .poster,
        font: .default,
        prefersLightText: true
    )

    static let progress = Theme(
        id: "progress",
        name: String(localized: "Progress"),
        isPremium: true,
        backgroundHexes: ["0E2433", "102A43"],
        primaryHex: "E7F6F2",
        secondaryHex: "9FB8C4",
        accentHex: "3DDCB7",
        numberStyle: .progress,
        font: .rounded,
        prefersLightText: true
    )

    static let calendarPaper = Theme(
        id: "calendar",
        name: String(localized: "Calendar"),
        isPremium: true,
        backgroundHexes: ["FBF7F0", "F4EFE6"],
        primaryHex: "1F2933",
        secondaryHex: "7B8794",
        accentHex: "D64545",
        numberStyle: .calendar,
        font: .serif,
        prefersLightText: false
    )

    static let neon = Theme(
        id: "neon",
        name: String(localized: "Neon"),
        isPremium: true,
        backgroundHexes: ["07070D", "120816"],
        primaryHex: "E8FBFF",
        secondaryHex: "C084FC",
        accentHex: "7AF0FF",
        numberStyle: .neon,
        font: .rounded,
        prefersLightText: true
    )

    static let all: [Theme] = [
        minimalLight, minimalDark, sunset, polaroid, poster, progress, calendarPaper, neon
    ]

    static func byID(_ id: String) -> Theme {
        all.first { $0.id == id } ?? sunset
    }
}

extension Color {
    init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&int)
        let red = Double((int >> 16) & 0xFF) / 255
        let green = Double((int >> 8) & 0xFF) / 255
        let blue = Double(int & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }
}
