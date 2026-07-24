import Testing
@testable import SACDIAAdmin

struct AppIdentityTests {
    @Test
    func exposesExpectedApplicationIdentity() {
        #expect(AppIdentity.displayName == "SACDIA Admin")
        #expect(AppIdentity.bundleIdentifier == "com.sacdia.admin")
    }
}
