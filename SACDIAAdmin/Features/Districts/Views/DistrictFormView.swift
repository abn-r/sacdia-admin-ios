import SwiftUI

struct DistrictFormView: View {
    let district: District?
    let listStore: DistrictsListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: DistrictFormStore
    @State private var confirmsDiscard = false

    init(
        district: District?,
        listStore: DistrictsListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.district = district
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(
            initialValue: DistrictFormStore(
                district: district,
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

                if let lookupError = listStore.lookupError {
                    Section {
                        OperationInlineErrorView(
                            error: lookupError,
                            retry: { Task { await listStore.load() } },
                            message: String(
                                localized: "No fue posible cargar los campos locales."
                            )
                        )
                    }
                }

                Section("Datos del distrito") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" {
                                store.validate(field: "name")
                            }
                        }
                        .accessibilityIdentifier("districts-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    Picker(
                        "Campo local",
                        selection: $store.draft.localFieldID
                    ) {
                        Text("Selecciona un campo local").tag(Int?.none)
                        ForEach(listStore.localFields) { localField in
                            Text(
                                optionLabel(
                                    localField.name,
                                    isActive: localField.isActive
                                )
                            )
                            .tag(Int?.some(localField.id))
                        }
                    }
                    .onChange(of: store.draft.localFieldID) { _, _ in
                        store.validate(field: "local_field_id")
                    }
                    .accessibilityIdentifier("districts-form-local-field")
                    FieldErrorView(issue: store.issue(for: "local_field_id"))

                    Toggle("Activo", isOn: $store.draft.isActive)
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: districtConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(
                district == nil
                    ? "Nuevo distrito"
                    : "Editar distrito"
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
                    .accessibilityIdentifier("districts-form-cancel")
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
                    .disabled(
                        store.mutationState == .saving
                            || listStore.localFields.isEmpty
                    )
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("districts-form-save")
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
            Button(
                "Descartar cambios",
                role: .destructive,
                action: dismiss.callAsFunction
            )
            .accessibilityIdentifier("districts-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }

    private func optionLabel(_ name: String, isActive: Bool) -> String {
        isActive ? name : String(localized: "\(name) (inactivo)")
    }
}
