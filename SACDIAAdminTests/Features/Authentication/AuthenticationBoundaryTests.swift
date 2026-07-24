import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Shared authentication contract", .serialized)
struct AuthenticationBoundaryTests {
    @Test
    func mfaBranchCarriesTheOpaqueChallengeInsteadOfCreatingAnAuthenticatedSession() {
        let challenge = MFAChallenge(preAuthenticationToken: "opaque-pre-auth-token")
        let session = Self.authenticatedSession

        #expect(AdminAuthenticationOutcome.mfaRequired(challenge) != .authenticated(session))
    }

    @Test
    func unavailableRepositoryFailsClosedWithoutAValidAPIConfiguration() async {
        let repository = UnavailableAdminAuthenticationRepository()

        await #expect(throws: AdminAuthenticationBoundaryError.contractUnavailable) {
            _ = try await repository.beginLogin(
                email: "admin@example.test",
                password: "correct horse battery staple"
            )
        }
    }

    @Test
    @MainActor
    func loginStoreRetainsChallengeAndSuppliesItWhenCompletingMfa() async {
        let repository = MFARequiredRepository()
        let store = LoginStore(repository: repository)
        store.email = "admin@example.test"
        store.password = "correct horse battery staple"

        await store.submit()

        let challenge = repository.challenge
        #expect(store.state == .mfaRequired)
        #expect(store.mfaChallenge == challenge)

        store.mfaCode = "123456"
        await store.submitMFA(challenge: challenge)

        let completedChallenge = await repository.completedChallenge
        #expect(store.state == .authenticated)
        #expect(completedChallenge == challenge)
        #expect(store.authenticatedSession == Self.authenticatedSession)
    }

    @Test
    func loginValidatesCanonicalProfileAndPersistsTheSharedSession() async throws {
        let host = "auth.login.contract.test"
        let accessToken = Self.jwt(mfaPending: false)
        let requests = AuthenticationRequests()
        URLProtocolStub.register(host: host) { request in
            requests.append(request)
            switch request.url?.path {
            case "/api/v1/auth/login":
                return Self.success(
                    request,
                    body: """
                    {"status":"success","data":{"accessToken":"\(accessToken)","refreshToken":"refresh-1","expiresAt":1900000000,"tokenType":"bearer","user":{"id":"admin-user","roles":["admin"]}}}
                    """
                )
            case "/api/v1/auth/me":
                return Self.success(request, body: Self.canonicalProfile)
            default:
                return .failure(URLError(.badURL))
            }
        }
        defer { URLProtocolStub.unregister(host: host) }

        let credentials = AuthenticationCredentials()
        let coordinator = SessionCoordinator(credentialStore: credentials)
        let repository = HTTPAdminAuthenticationRepository(
            client: APIClient(baseURL: Self.baseURL(host), session: Self.stubbedSession),
            sessionCoordinator: coordinator
        )

        let outcome = try await repository.beginLogin(
            email: "admin@example.test",
            password: "correct horse battery staple"
        )
        guard case let .authenticated(session) = outcome else {
            Issue.record("A non-MFA administrative login must establish a session")
            return
        }

        #expect(session.userID == "admin-user")
        #expect(session.authorization.permissions == [.countriesRead, .countriesUpdate])
        #expect(session.authorization.globalRoles == ["admin"])
        #expect(session.authorization.clubRoles == ["director-lf"])
        #expect(session.authorization.canAccessAdministrativePanel)
        #expect(await coordinator.currentAccessToken() == accessToken)
        #expect(await credentials.current() == RefreshCredential(rawValue: "refresh-1"))

        let captured = requests.values
        #expect(captured.map { $0.url?.path } == ["/api/v1/auth/login", "/api/v1/auth/me"])
        #expect(captured.map(\.httpMethod) == ["POST", "GET"])
        #expect(captured[0].value(forHTTPHeaderField: "Authorization") == nil)
        #expect(captured[1].value(forHTTPHeaderField: "Authorization") == "Bearer \(accessToken)")
        let loginBody = try Self.jsonBody(captured[0])
        #expect(loginBody["email"] as? String == "admin@example.test")
        #expect(loginBody["password"] as? String == "correct horse battery staple")
    }

    @Test
    func loginRejectsNonAdministrativeRolesBeforePersistingCredentials() async throws {
        let host = "auth.denied.contract.test"
        let requests = AuthenticationRequests()
        URLProtocolStub.register(host: host) { request in
            requests.append(request)
            return Self.success(
                request,
                body: """
                {"status":"success","data":{"accessToken":"\(Self.jwt(mfaPending: false))","refreshToken":"must-not-persist","expiresAt":1900000000,"tokenType":"bearer","user":{"id":"member-user","roles":["member"]}}}
                """
            )
        }
        defer { URLProtocolStub.unregister(host: host) }

        let credentials = AuthenticationCredentials()
        let coordinator = SessionCoordinator(credentialStore: credentials)
        let repository = HTTPAdminAuthenticationRepository(
            client: APIClient(baseURL: Self.baseURL(host), session: Self.stubbedSession),
            sessionCoordinator: coordinator
        )

        do {
            _ = try await repository.beginLogin(
                email: "member@example.test",
                password: "correct horse battery staple"
            )
            Issue.record("A non-administrative account must be denied")
        } catch let error as AdminAuthenticationBoundaryError {
            #expect(error == .administrativeRoleRequired)
        }

        #expect(requests.values.count == 1)
        #expect(await coordinator.currentAccessToken() == nil)
        #expect(await credentials.current() == nil)
    }

    @Test
    func loginRejectsAProfileWithoutCanonicalAdministrativeGrants() async throws {
        let host = "auth.profile-denied.contract.test"
        let accessToken = Self.jwt(mfaPending: false)
        let requests = AuthenticationRequests()
        URLProtocolStub.register(host: host) { request in
            requests.append(request)
            if request.url?.path == "/api/v1/auth/login" {
                return Self.success(
                    request,
                    body: """
                    {"status":"success","data":{"accessToken":"\(accessToken)","refreshToken":"must-not-persist","user":{"roles":["admin"]}}}
                    """
                )
            }
            return Self.success(
                request,
                body: """
                {"status":"success","data":{"user_id":"admin-user","authorization":{"grants":{"global_roles":[],"club_assignments":[]},"effective":{"permissions":["countries:read"]}}}}
                """
            )
        }
        defer { URLProtocolStub.unregister(host: host) }

        let credentials = AuthenticationCredentials()
        let coordinator = SessionCoordinator(credentialStore: credentials)
        let repository = HTTPAdminAuthenticationRepository(
            client: APIClient(baseURL: Self.baseURL(host), session: Self.stubbedSession),
            sessionCoordinator: coordinator
        )

        await #expect(throws: AdminAuthenticationBoundaryError.administrativeRoleRequired) {
            _ = try await repository.beginLogin(
                email: "admin@example.test",
                password: "correct horse battery staple"
            )
        }

        #expect(requests.values.map { $0.url?.path } == [
            "/api/v1/auth/login",
            "/api/v1/auth/me"
        ])
        #expect(await coordinator.currentAccessToken() == nil)
        #expect(await credentials.current() == nil)
    }

    @Test
    func restoresAKeychainSessionThroughRefreshAndCanonicalProfile() async throws {
        let host = "auth.restore.contract.test"
        let restoredAccessToken = Self.jwt(mfaPending: false)
        let requests = AuthenticationRequests()
        URLProtocolStub.register(host: host) { request in
            requests.append(request)
            if request.url?.path == "/api/v1/auth/refresh" {
                return Self.success(
                    request,
                    body: """
                    {"status":"success","data":{"accessToken":"\(restoredAccessToken)","refreshToken":"refresh-restored"}}
                    """
                )
            }
            return Self.success(request, body: Self.canonicalProfile)
        }
        defer { URLProtocolStub.unregister(host: host) }

        let credentials = AuthenticationCredentials(
            RefreshCredential(rawValue: "refresh-stored")
        )
        let coordinator = SessionCoordinator(credentialStore: credentials)
        let client = APIClient(baseURL: Self.baseURL(host), session: Self.stubbedSession)
        let repository = HTTPAdminAuthenticationRepository(
            client: client,
            sessionCoordinator: coordinator,
            refresher: HTTPAdminSessionRefresher(client: client)
        )

        let candidate = try await repository.restoreExistingSession()
        let restored = try #require(candidate)

        #expect(restored.userID == "admin-user")
        #expect(restored.authorization.canAccessAdministrativePanel)
        #expect(await coordinator.currentAccessToken() == restoredAccessToken)
        #expect(await credentials.current() == RefreshCredential(rawValue: "refresh-restored"))
        #expect(requests.values.map { $0.url?.path } == [
            "/api/v1/auth/refresh",
            "/api/v1/auth/me"
        ])
    }

    @Test
    func mfaUsesTheAal1TokenThenValidatesProfileWithTheAal2Token() async throws {
        let host = "auth.mfa.contract.test"
        let aal1Token = Self.jwt(mfaPending: true)
        let aal2Token = Self.jwt(mfaPending: false)
        let requests = AuthenticationRequests()
        URLProtocolStub.register(host: host) { request in
            requests.append(request)
            switch request.url?.path {
            case "/api/v1/auth/login":
                return Self.success(
                    request,
                    body: """
                    {"status":"success","data":{"accessToken":"\(aal1Token)","refreshToken":"refresh-mfa","expiresAt":1900000000,"tokenType":"bearer","user":{"id":"admin-user","roles":["admin"]}}}
                    """
                )
            case "/api/v1/auth/mfa/verify":
                return Self.success(
                    request,
                    body: """
                    {"verified":true,"accessToken":"\(aal2Token)"}
                    """
                )
            case "/api/v1/auth/me":
                return Self.success(request, body: Self.canonicalProfile)
            default:
                return .failure(URLError(.badURL))
            }
        }
        defer { URLProtocolStub.unregister(host: host) }

        let credentials = AuthenticationCredentials()
        let coordinator = SessionCoordinator(credentialStore: credentials)
        let repository = HTTPAdminAuthenticationRepository(
            client: APIClient(baseURL: Self.baseURL(host), session: Self.stubbedSession),
            sessionCoordinator: coordinator
        )

        let loginOutcome = try await repository.beginLogin(
            email: "admin@example.test",
            password: "correct horse battery staple"
        )
        guard case let .mfaRequired(challenge) = loginOutcome else {
            Issue.record("An aal1 token must require MFA")
            return
        }
        #expect(challenge.preAuthenticationToken == aal1Token)
        #expect(challenge.refreshCredential == RefreshCredential(rawValue: "refresh-mfa"))
        #expect(await coordinator.currentAccessToken() == nil)
        #expect(await credentials.current() == nil)

        let verifiedOutcome = try await repository.completeMFA(challenge: challenge, code: "123456")
        guard case let .authenticated(session) = verifiedOutcome else {
            Issue.record("A verified MFA challenge must establish the session")
            return
        }
        #expect(session.userID == "admin-user")
        #expect(await coordinator.currentAccessToken() == aal2Token)
        #expect(await credentials.current() == RefreshCredential(rawValue: "refresh-mfa"))

        let captured = requests.values
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/auth/login",
            "/api/v1/auth/mfa/verify",
            "/api/v1/auth/me"
        ])
        #expect(captured[1].value(forHTTPHeaderField: "Authorization") == "Bearer \(aal1Token)")
        #expect(captured[2].value(forHTTPHeaderField: "Authorization") == "Bearer \(aal2Token)")
        let mfaBody = try Self.jsonBody(captured[1])
        #expect(mfaBody["code"] as? String == "123456")
    }

    @Test
    func refreshLogoutAndRecoveryUseTheCanonicalCommonEndpoints() async throws {
        let host = "auth.session.contract.test"
        let refreshedAccessToken = Self.jwt(mfaPending: false)
        let requests = AuthenticationRequests()
        URLProtocolStub.register(host: host) { request in
            requests.append(request)
            let body = request.url?.path == "/api/v1/auth/refresh"
                ? """
                  {"status":"success","data":{"accessToken":"\(refreshedAccessToken)","refreshToken":"new-refresh","expiresAt":1900000001,"tokenType":"bearer"}}
                  """
                : """
                  {"success":true}
                  """
            return Self.success(request, body: body)
        }
        defer { URLProtocolStub.unregister(host: host) }

        let client = APIClient(baseURL: Self.baseURL(host), session: Self.stubbedSession)
        let renewal = try await HTTPAdminSessionRefresher(client: client).refresh(
            using: RefreshCredential(rawValue: "old-refresh")
        )
        try await HTTPAdminSessionTerminator(client: client).terminate(
            accessToken: "old-access",
            refreshCredential: RefreshCredential(rawValue: "new-refresh")
        )
        try await HTTPPasswordRecoveryRepository(client: client).requestPasswordReset(
            email: "admin@example.test"
        )

        #expect(renewal == SessionRenewal(
            accessToken: refreshedAccessToken,
            refreshCredential: RefreshCredential(rawValue: "new-refresh")
        ))
        let captured = requests.values
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/auth/refresh",
            "/api/v1/auth/logout",
            "/api/v1/auth/password/reset-request"
        ])
        #expect(captured.map(\.httpMethod) == ["POST", "POST", "POST"])
        #expect(captured[0].value(forHTTPHeaderField: "Authorization") == nil)
        #expect(captured[1].value(forHTTPHeaderField: "Authorization") == "Bearer old-access")
        #expect(captured[2].value(forHTTPHeaderField: "Authorization") == nil)
        #expect(try Self.jsonBody(captured[0])["refreshToken"] as? String == "old-refresh")
        #expect(try Self.jsonBody(captured[1])["refreshToken"] as? String == "new-refresh")
        #expect(try Self.jsonBody(captured[2])["email"] as? String == "admin@example.test")
    }

    @Test
    func refreshRejectsAnAal1TokenInsteadOfInstallingADowngradedSession() async {
        let host = "auth.refresh-mfa.contract.test"
        let aal1Token = Self.jwt(mfaPending: true)
        URLProtocolStub.register(host: host) { request in
            Self.success(
                request,
                body: """
                {"status":"success","data":{"accessToken":"\(aal1Token)","refreshToken":"refresh-mfa"}}
                """
            )
        }
        defer { URLProtocolStub.unregister(host: host) }

        let credentials = AuthenticationCredentials(
            RefreshCredential(rawValue: "old-refresh")
        )
        let coordinator = SessionCoordinator(credentialStore: credentials)
        let client = APIClient(baseURL: Self.baseURL(host), session: Self.stubbedSession)
        let repository = HTTPAdminAuthenticationRepository(
            client: client,
            sessionCoordinator: coordinator,
            refresher: HTTPAdminSessionRefresher(client: client)
        )
        await #expect(throws: AdminAuthenticationBoundaryError.mfaReauthenticationRequired) {
            _ = try await repository.restoreExistingSession()
        }
        #expect(await coordinator.currentAccessToken() == nil)
        #expect(await credentials.current() == nil)
    }

    fileprivate static let authenticatedSession = AuthenticatedAdminSession(
        userID: "admin-user",
        authorization: AuthorizationContext(
            permissions: [.countriesRead],
            globalRoles: ["admin"]
        )
    )

    private static let canonicalProfile = """
    {"status":"success","data":{"user_id":"admin-user","authorization":{"grants":{"global_roles":[{"role_name":"admin"}],"club_assignments":[{"role_name":"director-lf"}]},"effective":{"permissions":["countries:read","countries:update"]}}}}
    """

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }

    private static func baseURL(_ host: String) -> URL {
        URL(string: "https://\(host)/api/v1")!
    }

    private static func jwt(mfaPending: Bool) -> String {
        let payload = Data("{\"mfa_pending\":\(mfaPending)}".utf8)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        return "e30.\(payload).signature"
    }

    private static func success(
        _ request: URLRequest,
        body: String
    ) -> Result<(HTTPURLResponse, Data), Error> {
        .success((
            HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!,
            Data(body.utf8)
        ))
    }

    private static func jsonBody(_ request: URLRequest) throws -> [String: Any] {
        let data = try #require(request.httpBody)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}

private actor MFARequiredRepository: AdminAuthenticationRepository {
    let challenge = MFAChallenge(preAuthenticationToken: "opaque-pre-auth-token")
    private(set) var completedChallenge: MFAChallenge?

    func beginLogin(email: String, password: String) async throws -> AdminAuthenticationOutcome {
        .mfaRequired(challenge)
    }

    func completeMFA(challenge: MFAChallenge, code: String) async throws -> AdminAuthenticationOutcome {
        completedChallenge = challenge
        return .authenticated(AuthenticationBoundaryTests.authenticatedSession)
    }
}

private actor AuthenticationCredentials: SessionCredentialStore {
    private var credential: RefreshCredential?

    init(_ credential: RefreshCredential? = nil) {
        self.credential = credential
    }

    func load() async throws -> RefreshCredential? {
        credential
    }

    func save(_ credential: RefreshCredential) async throws {
        self.credential = credential
    }

    func delete() async throws {
        credential = nil
    }

    func current() -> RefreshCredential? {
        credential
    }
}

private final class AuthenticationRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage = [URLRequest]()

    var values: [URLRequest] {
        lock.withLock { storage }
    }

    func append(_ request: URLRequest) {
        lock.withLock { storage.append(request) }
    }
}
