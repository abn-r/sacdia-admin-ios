import Foundation

enum AppRoute: String, CaseIterable, Hashable, Identifiable, Sendable {
    case dashboard
    case reviews
    case management

    var id: Self { self }

    var title: String {
        switch self {
        case .dashboard: "Resumen"
        case .reviews: "Revisiones"
        case .management: "Gestión"
        }
    }

    var symbolName: String {
        switch self {
        case .dashboard: "rectangle.3.group"
        case .reviews: "checklist"
        case .management: "slider.horizontal.3"
        }
    }

    static func visible(for authorization: AuthorizationContext) -> [AppRoute] {
        var routes: [AppRoute] = [.dashboard]
        if authorization.canReviewEvidence {
            routes.append(.reviews)
        }
        if authorization.can(.countriesRead)
            || authorization.can(.countriesCreate)
            || authorization.can(.countriesUpdate)
            || authorization.can(.countriesDelete) {
            routes.append(.management)
        }
        return routes
    }
}
