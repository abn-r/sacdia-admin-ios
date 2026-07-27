import SwiftUI

struct CountryFormView: View {
    let country: Country?
    let listStore: CountriesListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: CountryFormStore
    @State private var confirmsDiscard = false

    init(country: Country?, listStore: CountriesListStore, onSaved: @escaping () async -> Void) {
        self.country = country; self.listStore = listStore; self.onSaved = onSaved
        _store = State(initialValue: CountryFormStore(country: country, repository: listStore.repository, authorization: listStore.authorization, networkAvailability: listStore.networkAvailability))
    }

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                if listStore.networkAvailability == .offline { OfflineBanner() }
                Section("Datos del país") {
                    TextField("Nombre", text: $store.draft.name).focused($focusedField, equals: "name").textInputAutocapitalization(.words).onChange(of: focusedField) { _, value in if value != "name" { store.validate(field: "name") } }.accessibilityIdentifier("countries-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))
                    TextField("Abreviatura", text: $store.draft.abbreviation).focused($focusedField, equals: "abbreviation").textInputAutocapitalization(.characters).onChange(of: focusedField) { _, value in if value != "abbreviation" { store.validate(field: "abbreviation") } }.accessibilityIdentifier("countries-form-abbreviation")
                    FieldErrorView(issue: store.issue(for: "abbreviation"))
                    Toggle("Activo", isOn: $store.draft.isActive)
                }
                if case let .failed(error) = store.mutationState { Section { OperationInlineErrorView(error: error, retry: nil, message: nil) } }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(country == nil ? "Nuevo país" : "Editar país")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { if store.isDirty { confirmsDiscard = true } else { dismiss() } }.frame(minHeight: DesignTokens.controlMinimumHeight).accessibilityIdentifier("countries-form-cancel") }
                ToolbarItem(placement: .confirmationAction) { Button("Guardar") { Task { @MainActor in if await store.save() != nil { await onSaved(); dismiss() } else { focusedField = store.issues.first?.field } } }.disabled(store.mutationState == .saving).frame(minHeight: DesignTokens.controlMinimumHeight).accessibilityIdentifier("countries-form-save") }
            }
        }
        .onChange(of: listStore.authorization) { _, value in store.synchronize(authorization: value, networkAvailability: listStore.networkAvailability) }
        .onChange(of: listStore.networkAvailability) { _, value in store.synchronize(authorization: listStore.authorization, networkAvailability: value) }
        .interactiveDismissDisabled(store.isDirty)
        .confirmationDialog("¿Descartar cambios?", isPresented: $confirmsDiscard, titleVisibility: .visible) { Button("Descartar cambios", role: .destructive, action: dismiss.callAsFunction).accessibilityIdentifier("countries-dirty-discard"); Button("Seguir editando", role: .cancel) {} }
    }
}
