import SwiftUI

struct InventoryCategoryFormView: View {
    let inventoryCategory: InventoryCategory?
    let listStore: InventoryCategoriesListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: InventoryCategoryFormStore
    @State private var confirmsDiscard = false

    init(inventoryCategory: InventoryCategory?, listStore: InventoryCategoriesListStore, onSaved: @escaping () async -> Void) {
        self.inventoryCategory = inventoryCategory
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(initialValue: InventoryCategoryFormStore(
            inventoryCategory: inventoryCategory,
            repository: listStore.repository,
            authorization: listStore.authorization,
            networkAvailability: listStore.networkAvailability
        ))
    }

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                if listStore.networkAvailability == .offline { OfflineBanner() }
                Section("Datos de la categoría") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in if value != "name" { store.validate(field: "name") } }
                        .accessibilityIdentifier("inventoryCategories-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    TextField("Identificador de icono", text: iconBinding)
                        .focused($focusedField, equals: "icon")
                        .keyboardType(.numberPad)
                        .onChange(of: focusedField) { _, value in if value != "icon" { store.validate(field: "icon") } }
                        .accessibilityIdentifier("inventoryCategories-form-icon")
                    FieldErrorView(issue: store.issue(for: "icon"))
                    Toggle("Activo", isOn: $store.draft.isActive)
                }
                Section("Traducciones opcionales") {
                    ForEach($store.draft.translations) { $translation in
                        DisclosureGroup(translation.locale) {
                            TextField("Nombre", text: $translation.name).textInputAutocapitalization(.words)
                        }
                        .accessibilityIdentifier("inventoryCategories-translations-\(translation.locale)")
                    }
                }
                if case let .failed(error) = store.mutationState {
                    Section { OperationInlineErrorView(error: error, retry: nil, message: inventoryCategoryConflictMessage(error)) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(inventoryCategory == nil ? "Nueva categoría" : "Editar categoría")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { if store.isDirty { confirmsDiscard = true } else { dismiss() } }
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("inventoryCategories-form-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task { @MainActor in
                            if await store.save() { await onSaved(); dismiss() }
                            else { focusedField = store.issues.first?.field }
                        }
                    }
                    .disabled(store.mutationState == .saving)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("inventoryCategories-form-save")
                }
            }
        }
        .onChange(of: listStore.authorization) { _, value in store.synchronize(authorization: value, networkAvailability: listStore.networkAvailability) }
        .onChange(of: listStore.networkAvailability) { _, value in store.synchronize(authorization: listStore.authorization, networkAvailability: value) }
        .interactiveDismissDisabled(store.isDirty)
        .confirmationDialog("¿Descartar cambios?", isPresented: $confirmsDiscard, titleVisibility: .visible) {
            Button("Descartar cambios", role: .destructive, action: dismiss.callAsFunction)
                .accessibilityIdentifier("inventoryCategories-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }

    private var iconBinding: Binding<String> {
        Binding(get: { store.iconText }, set: { store.updateIconText($0) })
    }
}
