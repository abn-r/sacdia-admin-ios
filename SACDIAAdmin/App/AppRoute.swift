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

        let canManageGeography = authorization.can(.countriesRead)
            || authorization.can(.countriesCreate)
            || authorization.can(.countriesUpdate)
            || authorization.can(.countriesDelete)
            || authorization.can(.unionsRead)
            || authorization.can(.unionsCreate)
            || authorization.can(.unionsUpdate)
            || authorization.can(.unionsDelete)
            || authorization.can(.localFieldsRead)
            || authorization.can(.localFieldsCreate)
            || authorization.can(.localFieldsUpdate)
            || authorization.can(.localFieldsDelete)
            || authorization.can(.districtsRead)
            || authorization.can(.districtsCreate)
            || authorization.can(.districtsUpdate)
            || authorization.can(.districtsDelete)
            || authorization.can(.churchesRead)
            || authorization.can(.churchesCreate)
            || authorization.can(.churchesUpdate)
            || authorization.can(.churchesDelete)
        let canManageCatalogs = authorization.isGlobalAdmin
            && (authorization.can(.catalogsRead)
                || authorization.can(.catalogsCreate)
                || authorization.can(.catalogsUpdate)
                || authorization.can(.catalogsDelete)
                || authorization.can(.camporeeEventTypesRead)
                || authorization.can(.camporeeEventTypesCreate)
                || authorization.can(.camporeeEventTypesUpdate)
                || authorization.can(.camporeeEventTypesDelete)
                || authorization.can(.honorCategoriesRead)
                || authorization.can(.honorCategoriesCreate)
                || authorization.can(.honorCategoriesUpdate)
                || authorization.can(.honorCategoriesDelete))
        if canManageGeography || canManageCatalogs {
            routes.append(.management)
        }
        return routes
    }
}
