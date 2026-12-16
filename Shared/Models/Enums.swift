import Foundation

enum CountMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case countdown
    case countUp
    case auto

    var id: String { rawValue }

    var title: String {
        switch self {
        case .countdown: String(localized: "Countdown")
        case .countUp: String(localized: "Count up")
        case .auto: String(localized: "Automatic")
        }
    }
}

enum EventCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case love
    case family
    case school
    case travel
    case holiday
    case personal
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .love: String(localized: "Love")
        case .family: String(localized: "Family")
        case .school: String(localized: "School")
        case .travel: String(localized: "Travel")
        case .holiday: String(localized: "Holiday")
        case .personal: String(localized: "Personal")
        case .other: String(localized: "Other")
        }
    }

    var symbolName: String {
        switch self {
        case .love: "heart"
        case .family: "house"
        case .school: "graduationcap"
        case .travel: "airplane"
        case .holiday: "gift"
        case .personal: "person"
        case .other: "circle"
        }
    }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable, Sendable {
    case none
    case yearly
    case monthly
    case lunarYearly
    case lunarMonthly

    var id: String { rawValue }

    var isLunar: Bool { self == .lunarYearly || self == .lunarMonthly }

    var title: String {
        switch self {
        case .none: String(localized: "Never")
        case .yearly: String(localized: "Every year")
        case .monthly: String(localized: "Every month")
        case .lunarYearly: String(localized: "Every year (lunar)")
        case .lunarMonthly: String(localized: "Every month (lunar)")
        }
    }
}

enum CountDirection: String, Equatable, Sendable {
    case left
    case ago
    case since
    case today
}
