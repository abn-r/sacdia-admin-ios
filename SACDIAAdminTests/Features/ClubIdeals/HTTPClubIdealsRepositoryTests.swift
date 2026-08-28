import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Club Ideals contract", .serialized)
struct HTTPClubIdealsRepositoryTests {
    @Test func sendsPublishedPathsAuthorizationAndPartialUpdateBody() async throws {
        let requests = ClubIdealLockedRequests()
        URLProtocolStub.register(host: "club-ideals.contract.test") { request in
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
        defer { URLProtocolStub.unregister(host: "club-ideals.contract.test") }

        let repository = HTTPClubIdealsRepository(
            client: APIClient(
                baseURL: URL(string: "https://club-ideals.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: ClubIdealFixedToken()
        )
        let original = ClubIdealDraft(
            name: "Leal",
            ideal: "Ser leal a Dios.",
            clubTypeID: 3,
            idealOrder: 1,
            isActive: true
        )
        let created = ClubIdealDraft(
            name: "Leal",
            ideal: "Ser leal a Dios.",
            clubTypeID: 3,
            idealOrder: 1,
            isActive: true
        )
        var updated = original
        updated.idealOrder = 2
        var clearsIdeal = original
        clearsIdeal.ideal = ""

        _ = try await repository.listClubIdeals()
        _ = try await repository.createClubIdeal(created)
        _ = try await repository.updateClubIdeal(id: 7, draft: updated, original: original)
        _ = try await repository.updateClubIdeal(id: 7, draft: clearsIdeal, original: original)
        _ = try await repository.deactivateClubIdeal(id: 7)

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/admin/club-ideals",
            "/api/v1/admin/club-ideals",
            "/api/v1/admin/club-ideals/7",
            "/api/v1/admin/club-ideals/7",
            "/api/v1/admin/club-ideals/7"
        ])
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token"
        })

        let createData = try #require(captured[1].httpBody)
        let create = try JSONSerialization.jsonObject(with: createData) as? [String: Any]
        #expect(create?["club_type_id"] as? Int == 3)
        #expect(create?["ideal_order"] as? Int == 1)

        let updateData = try #require(captured[2].httpBody)
        let update = try JSONSerialization.jsonObject(with: updateData) as? [String: Any]
        #expect(update?["ideal_order"] as? Int == 2)
        #expect(update?["club_type_id"] == nil)
        #expect(update?["name"] == nil)

        let clearData = try #require(captured[3].httpBody)
        let clear = try JSONSerialization.jsonObject(with: clearData) as? [String: Any]
        #expect(clear?["ideal"] as? String == "")
        #expect(clear?["ideal_order"] == nil)
        #expect(clear?["club_type_id"] == nil)
    }

    private static let listData = Data("""
    {"status":"success","data":[{"club_ideal_id":7,"name":"Leal","ideal":"Ser leal a Dios.","club_type_id":3,"ideal_order":1,"active":true}]}
    """.utf8)

    private static let itemData = Data("""
    {"status":"success","data":{"club_ideal_id":7,"name":"Leal","ideal":"Ser leal a Dios.","club_type_id":3,"ideal_order":1,"active":true}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct ClubIdealFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class ClubIdealLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] { lock.withLock { storage } }
    func append(_ request: URLRequest) { lock.withLock { storage.append(request) } }
}
