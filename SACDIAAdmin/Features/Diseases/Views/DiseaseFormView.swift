import SwiftUI

struct DiseaseFormView: View {
    let disease: Disease?
    let listStore: DiseasesListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: DiseaseFormStore
    @State private var confirmsDiscard = false

    init(
        disease: Disease?,
        listStore: DiseasesListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.disease = disease
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(
            initialValue: DiseaseFormStore(
                disease: disease,
                repository: listStore.repository,
                authorization: listStore.authorization,
                networkAvailability: listStore.networkAvailability
            )
        )
    }

    var body: some View {
        @Bindable var store = store

        NavigationStack {
            Form {
                if listStore.networkAvailability == .offline {
                    OfflineBanner()
                }

                Section("Datos de la enfermedad") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" {
                                store.validate(field: "name")
                            }
                        }
                        .accessibilityIdentifier("diseases-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    TextField("Descripción", text: $store.draft.description, axis: .vertical)
                        .lineLimit(3 ... 6)
                        .accessibilityIdentifier("diseases-form-description")

                    Toggle("Activo", isOn: $store.draft.isActive)
                }

                Section("Traducciones opcionales") {
                    ForEach($store.draft.translations) { $translation in
                        DisclosureGroup(translation.locale) {
                            TextField("Nombre", text: $translation.name)
                                .textInputAutocapitalization(.words)
                            TextField("Descripción", text: $translation.description, axis: .vertical)
                                .lineLimit(2 ... 4)
                        }
                        .accessibilityIdentifier("diseases-translations-\(translation.locale)")
                    }
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: diseaseConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(
                disease == nil
                    ? "Nueva enfermedad"
                    : "Editar enfermedad"
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        if store.isDirty {
                            confirmsDiscard = true
                        } else {
                            dismiss()
                        }
                    }
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("diseases-form-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task { @MainActor in
                            if await store.save() != nil {
                                await onSaved()
                                dismiss()
                            } else {
                                focusedField = store.issues.first?.field
                            }
                        }
                    }
                    .disabled(store.mutationState == .saving)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("diseases-form-save")
                }
            }
        }
        .onChange(of: listStore.authorization) { _, value in
            store.synchronize(
                authorization: value,
                networkAvailability: listStore.networkAvailability
            )
        }
        .onChange(of: listStore.networkAvailability) { _, value in
            store.synchronize(
                authorization: listStore.authorization,
                networkAvailability: value
            )
        }
        .interactiveDismissDisabled(store.isDirty)
        .confirmationDialog(
            "¿Descartar cambios?",
            isPresented: $confirmsDiscard,
            titleVisibility: .visible
        ) {
            Button("Descartar cambios", role: .destructive, action: dismiss.callAsFunction)
                .accessibilityIdentifier("diseases-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }
}
