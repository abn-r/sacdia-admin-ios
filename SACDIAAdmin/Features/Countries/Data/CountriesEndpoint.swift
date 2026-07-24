import Foundation

enum CountriesEndpoint {
    static let list = APIEndpoint(method: .get, path: "admin/countries", retryPolicy: .transientReadOnce)
    static func create(_ draft: CountryDraft) throws -> APIEndpoint { try endpoint(method: .post, path: "admin/countries", draft: draft) }
    static func update(id: Int, draft: CountryDraft) throws -> APIEndpoint { try endpoint(method: .patch, path: "admin/countries/\(id)", draft: draft) }
    static func deactivate(id: Int) -> APIEndpoint { APIEndpoint(method: .delete, path: "admin/countries/\(id)") }
    private static func endpoint(method: HTTPMethod, path: String, draft: CountryDraft) throws -> APIEndpoint { APIEndpoint(method: method, path: path, body: try JSONEncoder().encode(CountryMutationRequest(draft: draft))) }
}

private struct CountryMutationRequest: Encodable {
    let name: String
    let abbreviation: String
    let active: Bool

    init(draft: CountryDraft) { name = draft.name; abbreviation = draft.abbreviation; active = draft.isActive }
}
