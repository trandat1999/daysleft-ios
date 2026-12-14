import Foundation

enum Semver {
    /// True when `version` is greater than or equal to `minimum`.
    /// A missing minimum means there is no floor.
    static func satisfies(_ version: String, minimum: String?) -> Bool {
        guard let minimum, !minimum.isEmpty else { return true }
        return compare(normalize(version), normalize(minimum)) != .orderedAscending
    }

    static func compare(_ lhs: String, _ rhs: String) -> ComparisonResult {
        let left = parts(lhs)
        let right = parts(rhs)
        for index in 0..<3 {
            if left[index] < right[index] { return .orderedAscending }
            if left[index] > right[index] { return .orderedDescending }
        }
        return .orderedSame
    }

    private static func normalize(_ raw: String) -> String {
        raw.split(whereSeparator: { $0 == "-" || $0 == "+" }).first.map(String.init) ?? raw
    }

    private static func parts(_ raw: String) -> [Int] {
        let bits = raw.split(separator: ".").map { Int($0) ?? 0 }
        return [
            bits.count > 0 ? bits[0] : 0,
            bits.count > 1 ? bits[1] : 0,
            bits.count > 2 ? bits[2] : 0
        ]
    }
}
