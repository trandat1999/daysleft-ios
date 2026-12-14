import SwiftUI
import UIKit

enum AppColors {
    static let canvas = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0.07, green: 0.067, blue: 0.063, alpha: 1)
        }
        return UIColor(red: 0.965, green: 0.945, blue: 0.918, alpha: 1)
    })

    static let accent = Color(hex: "C73E66")

    static let card = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0.14, green: 0.13, blue: 0.12, alpha: 1)
        }
        return UIColor(red: 1, green: 0.992, blue: 0.976, alpha: 1)
    })
}
