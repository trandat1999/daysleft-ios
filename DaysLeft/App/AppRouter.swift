import SwiftUI

enum EditorMode: Identifiable, Equatable {
    case create
    case edit(UUID)

    var id: String {
        switch self {
        case .create: "create"
        case .edit(let id): id.uuidString
        }
    }
}

enum AppRoute: Hashable {
    case detail(UUID)
    case settings
}

struct AppRouter {
    var path = NavigationPath()
    var showPaywall = false
    var editor: EditorMode?
    var pendingThemeID: String?
}
