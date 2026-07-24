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
    let clubRoles: Set<String>

    init(
        permissions: Set<Permission>,
        globalRoles: Set<String> = [],
        clubRoles: Set<String> = []
    ) {
        self.permissions = permissions
        self.globalRoles = Set(globalRoles.map(Self.normalizeRole))
        self.clubRoles = Set(clubRoles.map(Self.normalizeRole))
    }

    static let unavailable = AuthorizationContext(permissions: [])

    static let allowedAdministrativeRoles: Set<String> = [
        "super-admin",
        "admin",
        "coordinator",
        "zone-coordinator",
        "general-coordinator",
        "pastor",
        "assistant-lf",
        "director-lf",
        "assistant-union",
        "director-union",
        "assistant-dia",
        "director-dia"
    ]

    var allRoles: Set<String> {
        globalRoles.union(clubRoles)
    }

    var canAccessAdministrativePanel: Bool {
        !allRoles.intersection(Self.allowedAdministrativeRoles).isEmpty
    }

    func can(_ permission: Permission) -> Bool {
        permissions.contains(permission)
    }

    var canReviewEvidence: Bool {
        !allRoles.intersection(["admin", "super-admin", "coordinator"]).isEmpty
    }

    private static func normalizeRole(_ role: String) -> String {
        role.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
