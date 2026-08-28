import SwiftUI

struct HonorCategoryFormView: View {
    let honorCategory: HonorCategory?
    let listStore: HonorCategoriesListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: HonorCategoryFormStore
    @State private var confirmsDiscard = false

    init(
        honorCategory: HonorCategory?,
        listStore: HonorCategoriesListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.honorCategory = honorCategory
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(initialValue: HonorCategoryFormStore(
            honorCategory: honorCategory,
            repository: listStore.repository,
            authorization: listStore.authorization,
            networkAvailability: listStore.networkAvailability
        ))
    }

    var body: some View {
        @Bindable var store = store

        NavigationStack {
            Form {
                if listStore.networkAvailability == .offline {
                    OfflineBanner()
                }

                Section("Datos de la categoría") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" { store.validate(field: "name") }
                        }
                        .accessibilityIdentifier("honor-categories-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    TextField("Descripción", text: $store.draft.description, axis: .vertical)
                        .lineLimit(3 ... 6)
                        .accessibilityIdentifier("honor-categories-form-description")

                    TextField("Icono (opcional)", text: iconBinding)
                        .focused($focusedField, equals: "icon")
                        .keyboardType(.numberPad)
                        .onChange(of: focusedField) { _, value in
                            if value != "icon" { store.validate(field: "icon") }
                        }
                        .accessibilityIdentifier("honor-categories-form-icon")
                    FieldErrorView(issue: store.issue(for: "icon"))

                    Toggle("Activo", isOn: $store.draft.isActive)
                }

                Section("Traducciones opcionales") {
                    Text("El contrato actual no devuelve traducciones existentes. Solo se enviarán los valores que captures en este formulario.")
                        .font(.footnote)
                        .foregroundStyle(Color.sacdiaTextSecondary)
                    ForEach($store.draft.translations) { $translation in
                        DisclosureGroup(translation.locale) {
                            TextField("Nombre", text: $translation.name)
                                .textInputAutocapitalization(.words)
                            TextField("Descripción", text: $translation.description, axis: .vertical)
                                .lineLimit(2 ... 4)
                        }
                        .accessibilityIdentifier("honor-categories-translations-\(translation.locale)")
                    }
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: honorCategoryConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(honorCategory == nil ? "Nueva categoría" : "Editar categoría")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        if store.isDirty { confirmsDiscard = true } else { dismiss() }
                    }
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("honor-categories-form-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task { @MainActor in
                            let saved = await store.save()
                            if saved != nil || store.mutationState == .succeeded {
                                await onSaved()
                                dismiss()
                            } else {
                                focusedField = store.issues.first?.field
                            }
                        }
                    }
                    .disabled(
                        store.mutationState == .saving
                            || store.mutationState == .validating
                    )
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("honor-categories-form-save")
                }
            }
        }
        .onChange(of: listStore.authorization) { _, value in
            store.synchronize(authorization: value, networkAvailability: listStore.networkAvailability)
        }
        .onChange(of: listStore.networkAvailability) { _, value in
            store.synchronize(authorization: listStore.authorization, networkAvailability: value)
        }
        .interactiveDismissDisabled(store.isDirty)
        .confirmationDialog(
            "¿Descartar cambios?",
            isPresented: $confirmsDiscard,
            titleVisibility: .visible
        ) {
            Button("Descartar cambios", role: .destructive, action: dismiss.callAsFunction)
                .accessibilityIdentifier("honor-categories-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }

    private var iconBinding: Binding<String> {
        Binding(
            get: { store.draft.icon.map(String.init) ?? "" },
            set: { store.draft.icon = Int($0) }
        )
    }
}
