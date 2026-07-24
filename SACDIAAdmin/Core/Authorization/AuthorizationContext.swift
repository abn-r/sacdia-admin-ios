import Foundation

struct Permission: Hashable, Sendable {
    let rawValue: String

    static let countriesRead = Permission(rawValue: "countries:read")
    static let countriesCreate = Permission(rawValue: "countries:create")
    static let countriesUpdate = Permission(rawValue: "countries:update")
    static let countriesDelete = Permission(rawValue: "countries:delete")
}

struct AuthorizationContext: Sendable, Equatable {
    let permissions: Set<Permission>
    let globalRoles: Set<String>

    init(permissions: Set<Permission>, globalRoles: Set<String> = []) { self.permissions = permissions; self.globalRoles = Set(globalRoles.map { $0.lowercased() }) }
    static let unavailable = AuthorizationContext(permissions: [])

    func can(_ permission: Permission) -> Bool {
        permissions.contains(permission)
    }

    var canReviewEvidence: Bool { !globalRoles.intersection(["admin", "super-admin", "coordinator"]).isEmpty }
}
