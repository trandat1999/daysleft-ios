import Foundation

private final class LocalizationBundleMarker {}

extension Bundle {
    /// The bundle that holds the Shared/ code and its string tables: the app,
    /// the widget extension, or the test bundle. Unlike `.main`, this also
    /// resolves in unit tests, so the plural rules are tested for real.
    static var daysLeft: Bundle { Bundle(for: LocalizationBundleMarker.self) }
}
