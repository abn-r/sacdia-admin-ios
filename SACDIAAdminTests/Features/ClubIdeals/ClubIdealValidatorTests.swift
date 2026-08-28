import Testing
@testable import SACDIAAdmin

@Suite("Validación de ideales de club")
struct ClubIdealValidatorTests {
    @Test func requiresPublishedCreateFieldsAndBoundsText() {
        let missing = ClubIdealValidator.validate(ClubIdealDraft(), isEditing: false)
        #expect(missing.map(\.field).contains("name"))
        #expect(missing.map(\.field).contains("club_type_id"))
        #expect(missing.map(\.field).contains("ideal_order"))

        let tooLong = ClubIdealValidator.validate(
            ClubIdealDraft(
                name: String(repeating: "a", count: 51),
                ideal: String(repeating: "b", count: 5_001),
                clubTypeID: 1,
                idealOrder: 1
            ),
            isEditing: false
        )
        #expect(tooLong.map(\.field).contains("name"))
        #expect(tooLong.map(\.field).contains("ideal"))
    }

    @Test func normalizesNameAndPreservesParentID() {
        let draft = ClubIdealValidator.normalized(
            ClubIdealDraft(
                name: "  Ser   leal a Dios ",
                ideal: "  Texto del ideal  ",
                clubTypeID: 7,
                idealOrder: 2
            )
        )

        #expect(draft.name == "Ser leal a Dios")
        #expect(draft.ideal == "Texto del ideal")
        #expect(draft.clubTypeID == 7)
    }

    @Test func doesNotRequireEditableParentWhenUpdating() {
        let issues = ClubIdealValidator.validate(
            ClubIdealDraft(name: "Lealtad", clubTypeID: nil, idealOrder: 1),
            isEditing: true
        )

        #expect(!issues.map(\.field).contains("club_type_id"))
    }
}
