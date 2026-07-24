import Foundation
import Testing
@testable import SACDIAAdmin

struct AppIdentityTests {
    @Test
    func exposesExpectedApplicationIdentity() {
        #expect(AppIdentity.displayName == "SACDIA Admin")
        #expect(AppIdentity.bundleIdentifier == "com.sacdia.admin")
    }

    @Test
    func debugConfigurationAcceptsOnlyLoopbackHTTPForLocalDevelopment() {
        let local = AppConfiguration(
            infoDictionary: ["SACDIA_API_BASE_URL": "http://localhost:3000/api/v1"]
        )
        let remote = AppConfiguration(
            infoDictionary: ["SACDIA_API_BASE_URL": "http://api.example.test/api/v1"]
        )
        let releasePolicy = AppConfiguration(
            infoDictionary: ["SACDIA_API_BASE_URL": "http://localhost:3000/api/v1"],
            allowsLocalDevelopmentHTTP: false
        )
        let localFallback = AppConfiguration(
            infoDictionary: [:],
            fallbackBaseURL: "http://localhost:3000/api/v1"
        )

        #expect(local.apiBaseURL == URL(string: "http://localhost:3000/api/v1"))
        #expect(localFallback.apiBaseURL == local.apiBaseURL)
        #expect(remote.apiBaseURL == nil)
        #expect(releasePolicy.apiBaseURL == nil)
    }
}
