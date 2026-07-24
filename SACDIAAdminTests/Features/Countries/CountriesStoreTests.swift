import Testing
@testable import SACDIAAdmin

@Suite("Estados de Countries")
@MainActor
struct CountriesStoreTests {
    @Test func filtersTheBoundedListLocally() async {
        let store = CountriesListStore(repository: CountriesFixtureRepository(), authorization: AuthorizationContext(permissions: [.countriesRead]), networkAvailability: .online)
        await store.load()
        store.query = ListQuery(text: "mx")
        #expect(store.filteredCountries.map(\.abbreviation) == ["MX"])
    }

    @Test func clearsSelectionWhenReadPermissionIsLost() async {
        let store = CountriesListStore(repository: CountriesFixtureRepository(), authorization: AuthorizationContext(permissions: [.countriesRead]), networkAvailability: .online)
        await store.load()
        store.synchronize(authorization: .unavailable, networkAvailability: .online)
        #expect(store.selectedCountryID == nil)
    }

    @Test func createUpdateAndDeactivateUseTheConcreteRepository() async {
        let repository = CountriesFixtureRepository()
        let permissions: Set<Permission> = [.countriesRead, .countriesCreate, .countriesUpdate, .countriesDelete]
        let store = CountriesListStore(repository: repository, authorization: AuthorizationContext(permissions: permissions), networkAvailability: .online)
        let form = CountryFormStore(country: nil, repository: repository, authorization: AuthorizationContext(permissions: permissions), networkAvailability: .online)
        form.draft = CountryDraft(name: "Chile", abbreviation: "CL")
        #expect(await form.save()?.abbreviation == "CL")
        let editForm = CountryFormStore(country: Country(id: 1, name: "México", abbreviation: "MX", isActive: true), repository: repository, authorization: AuthorizationContext(permissions: permissions), networkAvailability: .online)
        editForm.draft.name = "México actualizado"
        #expect(await editForm.save()?.name == "México actualizado")
        #expect(await store.deactivate(Country(id: 1, name: "México", abbreviation: "MX", isActive: true)))
        #expect(await repository.deactivateCalls == 1)
    }

    @Test func preservesDirtyFormAndRejectsMissingPermission() async {
        let form = CountryFormStore(country: Country(id: 1, name: "México", abbreviation: "MX", isActive: true), repository: CountriesFixtureRepository(), authorization: .unavailable, networkAvailability: .online)
        form.draft.name = "México actualizado"
        #expect(form.isDirty)
        #expect(await form.save() == nil)
    }
}

actor CountriesFixtureRepository: CountriesRepository {
    var deactivateCalls = 0
    func listCountries() async throws -> [Country] { [Country(id: 1, name: "México", abbreviation: "MX", isActive: true), Country(id: 2, name: "Canadá", abbreviation: "CA", isActive: true)] }
    func createCountry(_ draft: CountryDraft) async throws -> Country { Country(id: 3, name: draft.name, abbreviation: draft.abbreviation, isActive: draft.isActive) }
    func updateCountry(id: Int, draft: CountryDraft) async throws -> Country { Country(id: id, name: draft.name, abbreviation: draft.abbreviation, isActive: draft.isActive) }
    func deactivateCountry(id: Int) async throws -> Country { deactivateCalls += 1; return Country(id: id, name: "México", abbreviation: "MX", isActive: false) }
}
