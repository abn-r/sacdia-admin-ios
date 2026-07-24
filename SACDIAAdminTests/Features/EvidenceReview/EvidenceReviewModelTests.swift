import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Evidence Review model safety")
struct EvidenceReviewModelTests {
    @Test func usesTypeAndNumericValueAsACompositeIdentity() {
        let classID = EvidenceReviewID(type: .class, value: 42)
        let honorID = EvidenceReviewID(type: .honor, value: 42)

        #expect(classID != honorID)
        #expect(Set([classID, honorID]).count == 2)
    }

    @Test func rejectsNonHTTPSOrHostlessEvidenceURLs() {
        for value in ["http://files.example/evidence.pdf", "file:///private/evidence.pdf", "https:///missing-host.pdf"] {
            let dto = EvidenceFileDTO(
                evidenceFileID: 1,
                fileURL: value,
                fileName: "evidence.pdf",
                fileType: "application/pdf",
                uploadedAt: .now
            )

            #expect(throws: EvidenceReviewMappingError.self) {
                try EvidenceFile(dto: dto)
            }
        }
    }
}
