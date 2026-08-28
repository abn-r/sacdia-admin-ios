import Testing
@testable import SACDIAAdmin

@Suite("Estados de tipos de relación")
@MainActor
struct RelationshipTypesStoreTests {
    @Test func filtersListAndRespectsCatalogRBAC() async {
        let repository = RelationshipTypesFixtureRepository()
        let readOnly = AuthorizationContext(
            permissions: [.catalogsRead],
            globalRoles: ["admin"]
        )
        let store = RelationshipTypesListStore(
            repository: repository,
            authorization: readOnly,
            networkAvailability: .online
        )
        await store.load()
        store.query = ListQuery(text: "legal")

        #expect(store.filteredRelationshipTypes.map(\.id) == [fixtureRelationshipType.id])
        #expect(!store.canCreate)
        #expect(!store.canUpdate)
        #expect(!store.canDeactivate)
    }

    @Test func doesNotIssueEmptyPatchForAnUnchangedEdit() async {
        let repository = RelationshipTypesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = RelationshipTypeFormStore(
            relationshipType: fixtureRelationshipType,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )

        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .idle)
    }

    @Test func doesNotIssueEmptyPatchWhenWhitespaceNormalizesToOriginal() async {
        let repository = RelationshipTypesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = RelationshipTypeFormStore(
            relationshipType: fixtureRelationshipType,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.name = "  Tutor   legal  "
        form.draft.description = "  Representante legal  "

        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .idle)
    }

    @Test func sendsOriginalDraftForPartialUpdateAndRejectsOfflineBeforeMutation() async {
        let repository = RelationshipTypesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = RelationshipTypeFormStore(
            relationshipType: fixtureRelationshipType,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.description = "Relación de primer grado"

        #expect(await form.save()?.description == "Relación de primer grado")
        #expect(await repository.lastOriginal?.description == "Representante legal")

        form.synchronize(authorization: editor, networkAvailability: .offline)
        form.draft.name = "Tutor"
        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 1)
    }

    @Test func rejectsCatalogMutationWithoutGlobalAdminRole() async {
        let form = RelationshipTypeFormStore(
            relationshipType: fixtureRelationshipType,
            repository: RelationshipTypesFixtureRepository(),
            authorization: AuthorizationContext(permissions: [.catalogsUpdate]),
            networkAvailability: .online
        )
        form.draft.name = "Relación actualizada"

        #expect(await form.save() == nil)
        #expect(form.mutationState == .failed(permissionError))
    }
}

private let fixtureRelationshipType = RelationshipType(
    id: "7D5BFA43-2D20-453C-9166-CC98CD6CFA3A",
    name: "Tutor legal",
    description: "Representante legal",
    isActive: true
)

private actor RelationshipTypesFixtureRepository: RelationshipTypesRepository {
    var updateCalls = 0
    var lastOriginal: RelationshipTypeDraft?

    func listRelationshipTypes() async throws -> [RelationshipType] {
        [
            fixtureRelationshipType,
            RelationshipType(
                id: "B15F6BCF-6FE9-4656-9D5C-D08A11F1A745",
                name: "Madre",
                description: nil,
                isActive: false
            )
        ]
    }

    func createRelationshipType(_ draft: RelationshipTypeDraft) async throws -> RelationshipType {
        RelationshipType(
            id: "B0C3EB17-8BC6-423B-94E4-A56451077D1C",
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func updateRelationshipType(
        id: RelationshipType.ID,
        draft: RelationshipTypeDraft,
        original: RelationshipTypeDraft
    ) async throws -> RelationshipType {
        updateCalls += 1
        lastOriginal = original
        return RelationshipType(
            id: id,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func deactivateRelationshipType(id: RelationshipType.ID) async throws -> RelationshipType {
        RelationshipType(
            id: id,
            name: fixtureRelationshipType.name,
            description: fixtureRelationshipType.description,
            isActive: false
        )
    }
}
