import Foundation

enum TemplateLayout: String, Codable, Equatable, Sendable {
    case minimal
    case sunset
    case polaroid
    case poster
    case progress
    case calendar
    case neon
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = TemplateLayout(rawValue: raw) ?? .unknown
    }
}

enum FontFamilyToken: String, Codable, Equatable, Sendable {
    case system
    case rounded
    case serif
    case mono
    case condensed
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = FontFamilyToken(rawValue: raw) ?? .unknown
    }
}

enum FontWeightToken: String, Codable, Equatable, Sendable {
    case light
    case regular
    case medium
    case semibold
    case bold
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = FontWeightToken(rawValue: raw) ?? .unknown
    }
}

enum ContentModeToken: String, Codable, Equatable, Sendable {
    case cover
    case contain
    case fill
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = ContentModeToken(rawValue: raw) ?? .cover
    }
}

enum AlignmentToken: String, Codable, Equatable, Sendable {
    case leading
    case center
    case trailing
}

enum ProgressStyleToken: String, Codable, Equatable, Sendable {
    case none
    case bar
    case ring
}

enum ShadowToken: String, Codable, Equatable, Sendable {
    case none
    case soft
    case strong
}

struct TemplateColors: Codable, Equatable, Sendable {
    var background: String
    var foreground: String
    var accent: String
    var muted: String
    var surface: String?
    var onAccent: String?

    static let fallback = TemplateColors(
        background: "#F7F5F2",
        foreground: "#1C1917",
        accent: "#C4513C",
        muted: "#8A847C",
        surface: "#FFFFFF",
        onAccent: "#FFFFFF"
    )
}

struct GradientStop: Codable, Equatable, Sendable {
    var color: String
    var position: Double
}

struct TemplateGradient: Codable, Equatable, Sendable {
    var type: String
    var angle: Double
    var stops: [GradientStop]

    var isLinear: Bool { type == "linear" && stops.count >= 2 }
}

struct TemplateBackground: Codable, Equatable, Sendable {
    var assetKey: String?
    var url: String?
    var contentMode: ContentModeToken
    var overlayColor: String?
    var overlayOpacity: Double?

    enum CodingKeys: String, CodingKey {
        case assetKey, url, contentMode, overlayColor, overlayOpacity
    }

    init(
        assetKey: String? = nil,
        url: String? = nil,
        contentMode: ContentModeToken = .cover,
        overlayColor: String? = nil,
        overlayOpacity: Double? = nil
    ) {
        self.assetKey = assetKey
        self.url = url
        self.contentMode = contentMode
        self.overlayColor = overlayColor
        self.overlayOpacity = overlayOpacity
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        assetKey = try container.decodeIfPresent(String.self, forKey: .assetKey)
        url = try container.decodeIfPresent(String.self, forKey: .url)
        contentMode = try container.decodeIfPresent(ContentModeToken.self, forKey: .contentMode) ?? .cover
        overlayColor = try container.decodeIfPresent(String.self, forKey: .overlayColor)
        overlayOpacity = try container.decodeIfPresent(Double.self, forKey: .overlayOpacity)
    }
}

struct TypeStyle: Codable, Equatable, Sendable {
    var fontFamily: FontFamilyToken
    var weight: FontWeightToken
    var sizeScale: Double
    var tracking: Double
    var uppercased: Bool
    var color: String?

    enum CodingKeys: String, CodingKey {
        case fontFamily, weight, sizeScale, tracking, color
        case uppercased = "uppercase"
        case legacyUppercased = "uppercased"
    }

    static let fallbackTitle = TypeStyle(
        fontFamily: .system, weight: .medium, sizeScale: 1, tracking: 0, uppercased: false, color: nil
    )
    static let fallbackValue = TypeStyle(
        fontFamily: .rounded, weight: .semibold, sizeScale: 1, tracking: -1.2, uppercased: false, color: nil
    )
    static let fallbackLabel = TypeStyle(
        fontFamily: .system, weight: .medium, sizeScale: 0.85, tracking: 1.6, uppercased: true, color: nil
    )

    init(
        fontFamily: FontFamilyToken,
        weight: FontWeightToken,
        sizeScale: Double,
        tracking: Double = 0,
        uppercased: Bool = false,
        color: String? = nil
    ) {
        self.fontFamily = fontFamily
        self.weight = weight
        self.sizeScale = min(max(sizeScale, 0.5), 2)
        self.tracking = tracking
        self.uppercased = uppercased
        self.color = color
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        fontFamily = try container.decodeIfPresent(FontFamilyToken.self, forKey: .fontFamily) ?? .system
        weight = try container.decodeIfPresent(FontWeightToken.self, forKey: .weight) ?? .regular
        let scale = try container.decodeIfPresent(Double.self, forKey: .sizeScale) ?? 1
        sizeScale = min(max(scale, 0.5), 2)
        tracking = try container.decodeIfPresent(Double.self, forKey: .tracking) ?? 0
        if let flag = try container.decodeIfPresent(Bool.self, forKey: .uppercased) {
            uppercased = flag
        } else {
            uppercased = try container.decodeIfPresent(Bool.self, forKey: .legacyUppercased) ?? false
        }
        color = try container.decodeIfPresent(String.self, forKey: .color)
    }
}

struct TemplateTypography: Codable, Equatable, Sendable {
    var title: TypeStyle
    var value: TypeStyle
    var label: TypeStyle

    static let fallback = TemplateTypography(
        title: .fallbackTitle,
        value: .fallbackValue,
        label: .fallbackLabel
    )
}

struct TemplateChrome: Codable, Equatable, Sendable {
    var cornerRadius: Double
    var padding: Double
    var alignment: AlignmentToken
    var progressStyle: ProgressStyleToken
    var shadow: ShadowToken
    var borderWidth: Double
    var borderColor: String?
    var showWatermark: Bool

    enum CodingKeys: String, CodingKey {
        case cornerRadius, padding, alignment, progressStyle, shadow, borderWidth, borderColor, showWatermark
    }

    static let fallback = TemplateChrome(
        cornerRadius: 22,
        padding: 16,
        alignment: .leading,
        progressStyle: .none,
        shadow: .soft,
        borderWidth: 0,
        borderColor: nil,
        showWatermark: false
    )

    init(
        cornerRadius: Double,
        padding: Double,
        alignment: AlignmentToken,
        progressStyle: ProgressStyleToken,
        shadow: ShadowToken,
        borderWidth: Double,
        borderColor: String?,
        showWatermark: Bool
    ) {
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.alignment = alignment
        self.progressStyle = progressStyle
        self.shadow = shadow
        self.borderWidth = borderWidth
        self.borderColor = borderColor
        self.showWatermark = showWatermark
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        cornerRadius = try container.decodeIfPresent(Double.self, forKey: .cornerRadius) ?? 22
        padding = try container.decodeIfPresent(Double.self, forKey: .padding) ?? 16
        alignment = try container.decodeIfPresent(AlignmentToken.self, forKey: .alignment) ?? .leading
        progressStyle = try container.decodeIfPresent(ProgressStyleToken.self, forKey: .progressStyle) ?? .none
        shadow = try container.decodeIfPresent(ShadowToken.self, forKey: .shadow) ?? .none
        borderWidth = try container.decodeIfPresent(Double.self, forKey: .borderWidth) ?? 0
        borderColor = try container.decodeIfPresent(String.self, forKey: .borderColor)
        showWatermark = try container.decodeIfPresent(Bool.self, forKey: .showWatermark) ?? false
    }
}

/// Visual tokens for one template. Executable content is never accepted.
/// Schema versions other than 1, and layouts this build does not know, render as minimal.
struct TemplateDefinition: Codable, Equatable, Sendable {
    var schemaVersion: Int
    var layout: TemplateLayout
    var colors: TemplateColors
    var gradient: TemplateGradient?
    var backgroundImage: TemplateBackground?
    var typography: TemplateTypography
    var chrome: TemplateChrome

    enum CodingKeys: String, CodingKey {
        case schemaVersion, layout, colors, gradient, backgroundImage, typography, chrome
    }

    var resolvedLayout: TemplateLayout {
        guard schemaVersion == Self.supportedSchema else { return .minimal }
        return layout == .unknown ? .minimal : layout
    }

    static let supportedSchema = 1

    static let fallback = TemplateDefinition(
        schemaVersion: supportedSchema,
        layout: .minimal,
        colors: .fallback,
        gradient: nil,
        backgroundImage: nil,
        typography: .fallback,
        chrome: .fallback
    )

    init(
        schemaVersion: Int,
        layout: TemplateLayout,
        colors: TemplateColors,
        gradient: TemplateGradient?,
        backgroundImage: TemplateBackground?,
        typography: TemplateTypography,
        chrome: TemplateChrome
    ) {
        self.schemaVersion = schemaVersion
        self.layout = layout
        self.colors = colors
        self.gradient = gradient
        self.backgroundImage = backgroundImage
        self.typography = typography
        self.chrome = chrome
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let version = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 0
        guard version == Self.supportedSchema else {
            var fallback = TemplateDefinition.fallback
            fallback.schemaVersion = version
            self = fallback
            return
        }
        schemaVersion = version
        layout = Self.lossy(TemplateLayout.self, .layout, container) ?? .unknown
        colors = Self.lossy(TemplateColors.self, .colors, container) ?? .fallback
        gradient = Self.lossy(TemplateGradient.self, .gradient, container)
        backgroundImage = Self.lossy(TemplateBackground.self, .backgroundImage, container)
        typography = Self.lossy(TemplateTypography.self, .typography, container) ?? .fallback
        chrome = Self.lossy(TemplateChrome.self, .chrome, container) ?? .fallback
    }

    private static func lossy<T: Decodable>(
        _ type: T.Type,
        _ key: CodingKeys,
        _ container: KeyedDecodingContainer<CodingKeys>
    ) -> T? {
        do {
            return try container.decodeIfPresent(T.self, forKey: key)
        } catch {
            return nil
        }
    }
}

extension TemplateLayout {
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension FontFamilyToken {
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension FontWeightToken {
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension ContentModeToken {
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

extension TemplateBackground {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(assetKey, forKey: .assetKey)
        try container.encodeIfPresent(url, forKey: .url)
        try container.encode(contentMode, forKey: .contentMode)
        try container.encodeIfPresent(overlayColor, forKey: .overlayColor)
        try container.encodeIfPresent(overlayOpacity, forKey: .overlayOpacity)
    }
}

extension TypeStyle {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(fontFamily, forKey: .fontFamily)
        try container.encode(weight, forKey: .weight)
        try container.encode(sizeScale, forKey: .sizeScale)
        try container.encode(tracking, forKey: .tracking)
        try container.encode(uppercased, forKey: .uppercased)
        try container.encodeIfPresent(color, forKey: .color)
    }
}

extension TemplateChrome {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(cornerRadius, forKey: .cornerRadius)
        try container.encode(padding, forKey: .padding)
        try container.encode(alignment, forKey: .alignment)
        try container.encode(progressStyle, forKey: .progressStyle)
        try container.encode(shadow, forKey: .shadow)
        try container.encode(borderWidth, forKey: .borderWidth)
        try container.encodeIfPresent(borderColor, forKey: .borderColor)
        try container.encode(showWatermark, forKey: .showWatermark)
    }
}

extension TemplateDefinition {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(layout, forKey: .layout)
        try container.encode(colors, forKey: .colors)
        try container.encodeIfPresent(gradient, forKey: .gradient)
        try container.encodeIfPresent(backgroundImage, forKey: .backgroundImage)
        try container.encode(typography, forKey: .typography)
        try container.encode(chrome, forKey: .chrome)
    }
}
