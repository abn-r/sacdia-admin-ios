import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Relationship Types contract", .serialized)
struct HTTPRelationshipTypesRepositoryTests {
    @Test func sendsPublishedUUIDPathsAuthorizationAndPartialUpdateBody() async throws {
        let requests = RelationshipTypeLockedRequests()
        URLProtocolStub.register(host: "relationship-types.contract.test") { request in
            requests.append(request)
            let data = request.httpMethod == "GET" ? Self.listData : Self.itemData
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return .success((response, data))
        }
        defer { URLProtocolStub.unregister(host: "relationship-types.contract.test") }

        let repository = HTTPRelationshipTypesRepository(
            client: APIClient(
                baseURL: URL(string: "https://relationship-types.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: RelationshipTypeFixedToken()
        )
        let original = RelationshipTypeDraft(
            name: "Tutor legal",
            description: "Representante legal",
            isActive: true
        )
        var updated = original
        updated.description = ""

        _ = try await repository.listRelationshipTypes()
        _ = try await repository.createRelationshipType(original)
        _ = try await repository.updateRelationshipType(
            id: "7D5BFA43-2D20-453C-9166-CC98CD6CFA3A",
            draft: updated,
            original: original
        )
        _ = try await repository.deactivateRelationshipType(
            id: "7D5BFA43-2D20-453C-9166-CC98CD6CFA3A"
        )

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/admin/relationship-types",
            "/api/v1/admin/relationship-types",
            "/api/v1/admin/relationship-types/7D5BFA43-2D20-453C-9166-CC98CD6CFA3A",
            "/api/v1/admin/relationship-types/7D5BFA43-2D20-453C-9166-CC98CD6CFA3A"
        ])
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token"
        })

        let createData = try #require(captured[1].httpBody)
        let create = try JSONSerialization.jsonObject(with: createData) as? [String: Any]
        #expect(create?["name"] as? String == "Tutor legal")
        #expect(create?["description"] as? String == "Representante legal")

        let updateData = try #require(captured[2].httpBody)
        let update = try JSONSerialization.jsonObject(with: updateData) as? [String: Any]
        #expect(update?["description"] as? String == "")
        #expect(update?["name"] == nil)
        #expect(update?["active"] == nil)
    }

    private static let listData = Data("""
    {"status":"success","data":[{"relationship_type_id":"7D5BFA43-2D20-453C-9166-CC98CD6CFA3A","name":"Tutor legal","description":"Representante legal","active":true,"translations":[]}]}
    """.utf8)

    private static let itemData = Data("""
    {"status":"success","data":{"relationship_type_id":"7D5BFA43-2D20-453C-9166-CC98CD6CFA3A","name":"Tutor legal","description":"Representante legal","active":true,"translations":[]}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct RelationshipTypeFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class RelationshipTypeLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] { lock.withLock { storage } }
    func append(_ request: URLRequest) { lock.withLock { storage.append(request) } }
}
