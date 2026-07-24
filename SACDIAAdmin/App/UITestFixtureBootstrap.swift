import Foundation
import SwiftUI

/// Deterministic UI-test data is compiled only into DEBUG builds and requires a per-launch session
/// sent through both arguments and environment. A launch argument alone never enables fixtures.
@MainActor
struct UITestFixtureConfiguration {
    let container: AppContainer
    let dynamicTypeSize: DynamicTypeSize?
    let reduceMotion: Bool?
}

@MainActor
enum UITestFixtureBootstrap {
    static func configurationIfTrusted() -> UITestFixtureConfiguration? {
        #if DEBUG
        guard let request = trustedRequest else { return nil }
        return makeConfiguration(for: request)
        #else
        return nil
        #endif
    }

    static func containerIfTrusted() -> AppContainer? {
        configurationIfTrusted()?.container
    }

    #if DEBUG
    private enum Scenario: String {
        case signedOut = "signed-out"
        case shell
        case countriesOffline = "countries-offline"
        case reviews
    }

    private struct Request {
        let scenario: Scenario
        let dynamicTypeSize: DynamicTypeSize?
        let reduceMotion: Bool?
    }

    private static var trustedRequest: Request? {
        let processInfo = ProcessInfo.processInfo
        guard let argumentIndex = processInfo.arguments.firstIndex(of: "-ui-fixture"),
              processInfo.arguments.indices.contains(argumentIndex + 1),
              let scenario = Scenario(rawValue: processInfo.arguments[argumentIndex + 1]),
              let sessionIndex = processInfo.arguments.firstIndex(of: "-ui-fixture-session"),
              processInfo.arguments.indices.contains(sessionIndex + 1),
              let argumentSession = UUID(uuidString: processInfo.arguments[sessionIndex + 1]),
              let environmentSessionValue = processInfo.environment["SACDIA_UI_TEST_SESSION"],
              let environmentSession = UUID(uuidString: environmentSessionValue),
              argumentSession == environmentSession else {
            return nil
        }

        let dynamicTypeSize: DynamicTypeSize?
        switch processInfo.environment["SACDIA_UI_DYNAMIC_TYPE"] {
        case nil: dynamicTypeSize = nil
        case "accessibility5": dynamicTypeSize = .accessibility5
        default: return nil
        }

        let reduceMotion: Bool?
        switch processInfo.environment["SACDIA_UI_REDUCE_MOTION"] {
        case nil: reduceMotion = nil
        case "0": reduceMotion = false
        case "1": reduceMotion = true
        default: return nil
        }

        return Request(scenario: scenario, dynamicTypeSize: dynamicTypeSize, reduceMotion: reduceMotion)
    }

    private static func makeConfiguration(for request: Request) -> UITestFixtureConfiguration? {
        guard let evidenceFixtures = UITestEvidenceFixtures.make() else { return nil }
        let session = AppSession()
        if request.scenario != .signedOut {
            session.establishAuthorizedSession(
                AuthorizationContext(
                    permissions: [.countriesRead, .countriesCreate, .countriesUpdate, .countriesDelete],
                    globalRoles: ["coordinator"]
                )
            )
        }
        if request.scenario == .countriesOffline {
            session.networkAvailability = .offline
        }

        let container = AppContainer(
            session: session,
            countriesRepository: UITestCountriesRepository(),
            reviewRepository: UITestEvidenceReviewRepository(fixtures: evidenceFixtures),
            authenticationRepository: UITestAuthenticationRepository(),
            passwordRecoveryRepository: UITestPasswordRecoveryRepository(),
            // UI fixtures deliberately bypass the protected cache decorator: their in-memory data
            // contains no account data and must never create a filesystem artifact.
            useProtectedCountriesRepository: false
        )
        return UITestFixtureConfiguration(
            container: container,
            dynamicTypeSize: request.dynamicTypeSize,
            reduceMotion: request.reduceMotion
        )
    }
    #endif
}

#if DEBUG
private actor UITestCountriesRepository: CountriesReadCache {
    private var countries = [
        Country(id: 1, name: "País de prueba", abbreviation: "PT", isActive: true),
        Country(id: 2, name: "Territorio de prueba", abbreviation: "TT", isActive: true)
    ]

    func cachedCountries() async -> [Country]? { countries }
    func invalidateCountriesCache() async {}
    func listCountries() async throws -> [Country] { countries }

    func createCountry(_ draft: CountryDraft) async throws -> Country {
        let country = Country(
            id: (countries.map(\.id).max() ?? 0) + 1,
            name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines),
            abbreviation: draft.abbreviation.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
            isActive: draft.isActive
        )
        countries.append(country)
        return country
    }

    func updateCountry(id: Country.ID, draft: CountryDraft) async throws -> Country {
        let country = Country(id: id, name: draft.name, abbreviation: draft.abbreviation, isActive: draft.isActive)
        countries.replace(country, matching: id)
        return country
    }

    func deactivateCountry(id: Country.ID) async throws -> Country {
        guard let existing = countries.first(where: { $0.id == id }) else {
            throw CountriesBoundaryError.administrativeSessionUnavailable
        }
        let country = Country(id: id, name: existing.name, abbreviation: existing.abbreviation, isActive: false)
        countries.replace(country, matching: id)
        return country
    }
}

private actor UITestEvidenceReviewRepository: EvidenceReviewRepository {
    private let fixtures: UITestEvidenceFixtures
    private var pendingItems: [EvidenceReviewItem]

    init(fixtures: UITestEvidenceFixtures) {
        self.fixtures = fixtures
        pendingItems = fixtures.items
    }

    func pending(page: Int, limit: Int, type: EvidenceType?) async throws -> EvidenceReviewPage {
        let filtered = type.map { requestedType in pendingItems.filter { $0.id.type == requestedType } } ?? pendingItems
        return EvidenceReviewPage(items: filtered, total: filtered.count, page: page, limit: limit)
    }

    func detail(id: EvidenceReviewID) async throws -> EvidenceReviewDetail {
        guard let detail = fixtures.details[id] else {
            throw EvidenceReviewBoundaryError.contractUnavailable
        }
        return detail
    }

    func approve(id: EvidenceReviewID, comments: String?) async throws {
        pendingItems.removeAll { $0.id == id }
    }

    func reject(id: EvidenceReviewID, reason: String) async throws {
        pendingItems.removeAll { $0.id == id }
    }

    func history(id: EvidenceReviewID) async throws -> [EvidenceReviewHistoryEntry] {
        fixtures.histories[id] ?? []
    }
}

private struct UITestAuthenticationRepository: AdminAuthenticationRepository {
    func beginLogin(email: String, password: String) async throws -> AdminAuthenticationOutcome {
        .authenticated(Self.session)
    }

    func completeMFA(challenge: MFAChallenge, code: String) async throws -> AdminAuthenticationOutcome {
        .authenticated(Self.session)
    }

    private static let session = AuthenticatedAdminSession(
        userID: "ui-fixture-admin",
        authorization: AuthorizationContext(
            permissions: [.countriesRead, .countriesCreate, .countriesUpdate, .countriesDelete],
            globalRoles: ["admin"]
        )
    )
}

private struct UITestPasswordRecoveryRepository: PasswordRecoveryRepository {
    func requestPasswordReset(email: String) async throws {}
}

private struct UITestEvidenceFixtures: Sendable {
    let items: [EvidenceReviewItem]
    let details: [EvidenceReviewID: EvidenceReviewDetail]
    let histories: [EvidenceReviewID: [EvidenceReviewHistoryEntry]]

    init() throws {
        let classID = EvidenceReviewID(type: .class, value: 101)
        let honorID = EvidenceReviewID(type: .honor, value: 202)
        let details: [EvidenceReviewID: EvidenceReviewDetail] = [
            classID: try Self.detail(json: """
        {"id":101,"type":"class","status":"PENDING_REVIEW","member_name":"Cuenta de prueba","member_is_deleted":false,"member_id":"fixture-member-1","entity_name":"Clase de prueba","section_name":"Unidad 1","entity_description":"Descripción determinista para UI tests.","module_name":"Clases","file_count":1,"submitted_at":"2026-07-23T12:00:00Z","validated_at":null,"rejection_reason":null,"files":[{"evidence_file_id":7001,"file_url":"https://fixtures.invalid/class-proof.pdf","file_name":"class-proof.pdf","file_type":"application/pdf","uploaded_at":"2026-07-23T12:00:00Z"}],"validated_by_name":null,"honor_review_packet":null}
        """),
            honorID: try Self.detail(json: """
        {"id":202,"type":"honor","status":"SUBMITTED","member_name":"Cuenta de prueba","member_is_deleted":false,"member_id":"fixture-member-2","entity_name":"Honor de prueba","section_name":"Requisitos","entity_description":"Paquete de honor determinista.","module_name":"Honores","file_count":1,"submitted_at":"2026-07-23T12:00:00Z","validated_at":null,"rejection_reason":null,"files":[],"validated_by_name":null,"honor_review_packet":{"user_honor_id":900,"honor_id":90,"honor_name":"Honor de prueba","validation_status":"PENDING_REVIEW","completion_mode":"requirements","progress":{"total_requirements":1,"completed_count":1,"progress_percentage":100},"completed_format_file":null,"general_files":[],"requirement_files":[],"requirements":[{"requirement_id":1,"requirement_number":"1","display_label":"Requisito de prueba","requirement_text":"Entrega una evidencia de prueba.","requires_evidence":true,"completed":true,"text_response":"Respuesta de prueba.","completed_at":"2026-07-23T12:00:00Z","evidence_count":1,"evidences":[{"evidence_file_id":8001,"file_url":"https://fixtures.invalid/honor-proof.pdf","file_name":"honor-proof.pdf","file_type":"application/pdf","uploaded_at":"2026-07-23T12:00:00Z"}]}]}}
        """)
        ]
        self.details = details
        items = details.values.map(\.item).sorted { $0.id.value < $1.id.value }
        histories = [
            classID: [try Self.history(json: """
        {"action":"submitted","performed_by_name":"Sistema de pruebas","comment":"Evidencia enviada.","created_at":"2026-07-23T12:00:00Z"}
        """, id: classID)],
            honorID: [try Self.history(json: """
        {"action":"reviewed","performed_by_name":"Sistema de pruebas","comment":"Honor listo para revisión.","created_at":"2026-07-23T12:00:00Z"}
        """, id: honorID)]
        ]
    }

    static func make() -> UITestEvidenceFixtures? {
        do {
            return try UITestEvidenceFixtures()
        } catch {
            return nil
        }
    }

    private static func detail(json: String) throws -> EvidenceReviewDetail {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try EvidenceReviewDetail(dto: decoder.decode(EvidenceReviewDetailDTO.self, from: Data(json.utf8)))
    }

    private static func history(json: String, id: EvidenceReviewID) throws -> EvidenceReviewHistoryEntry {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return EvidenceReviewHistoryEntry(
            dto: try decoder.decode(EvidenceReviewHistoryEntryDTO.self, from: Data(json.utf8)),
            reviewID: id
        )
    }
}

private extension Array where Element == Country {
    mutating func replace(_ country: Country, matching id: Country.ID) {
        guard let index = firstIndex(where: { $0.id == id }) else { return }
        self[index] = country
    }
}
#endif
