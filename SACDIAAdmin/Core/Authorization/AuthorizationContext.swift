import Foundation

struct Permission: Hashable, Sendable {
    let rawValue: String

    static let countriesRead = Permission(rawValue: "countries:read")
    static let countriesCreate = Permission(rawValue: "countries:create")
    static let countriesUpdate = Permission(rawValue: "countries:update")
    static let countriesDelete = Permission(rawValue: "countries:delete")
    static let unionsRead = Permission(rawValue: "unions:read")
    static let unionsCreate = Permission(rawValue: "unions:create")
    static let unionsUpdate = Permission(rawValue: "unions:update")
    static let unionsDelete = Permission(rawValue: "unions:delete")
    static let localFieldsRead = Permission(rawValue: "local_fields:read")
    static let localFieldsCreate = Permission(rawValue: "local_fields:create")
    static let localFieldsUpdate = Permission(rawValue: "local_fields:update")
    static let localFieldsDelete = Permission(rawValue: "local_fields:delete")
    static let districtsRead = Permission(rawValue: "districts:read")
    static let districtsCreate = Permission(rawValue: "districts:create")
    static let districtsUpdate = Permission(rawValue: "districts:update")
    static let districtsDelete = Permission(rawValue: "districts:delete")
    static let churchesRead = Permission(rawValue: "churches:read")
    static let churchesCreate = Permission(rawValue: "churches:create")
    static let churchesUpdate = Permission(rawValue: "churches:update")
    static let churchesDelete = Permission(rawValue: "churches:delete")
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
