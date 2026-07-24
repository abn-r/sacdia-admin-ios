import Testing
@testable import SACDIAAdmin

@Suite("Primitivas operativas")
struct OperationStateTests {
    @Test func filtersLocallyWithoutAssumingServerQueryParameters() {
        let query = ListQuery(text: "mex")
        #expect(query.matches(["México", "MX"]))
        #expect(!query.matches(["Canadá", "CA"]))
    }

    @Test func mapsServerViolationToFormIssue() {
        let issue = FormIssue(FieldViolation(field: "name", message: "already exists"))
        #expect(issue.field == "name")
        #expect(issue.message == "already exists")
    }
}
