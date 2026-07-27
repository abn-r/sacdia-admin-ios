import SwiftUI

struct LocalFieldFormView: View {
    let localField: LocalField?
    let listStore: LocalFieldsListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: LocalFieldFormStore
    @State private var confirmsDiscard = false

    init(
        localField: LocalField?,
        listStore: LocalFieldsListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.localField = localField
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(
            initialValue: LocalFieldFormStore(
                localField: localField,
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
                            message: String(localized: "No fue posible cargar las uniones.")
                        )
                    }
                }

                Section("Datos del campo local") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" {
                                store.validate(field: "name")
                            }
                        }
                        .accessibilityIdentifier("local-fields-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    TextField("Abreviatura", text: $store.draft.abbreviation)
                        .focused($focusedField, equals: "abbreviation")
                        .textInputAutocapitalization(.characters)
                        .onChange(of: focusedField) { _, value in
                            if value != "abbreviation" {
                                store.validate(field: "abbreviation")
                            }
                        }
                        .accessibilityIdentifier("local-fields-form-abbreviation")
                    FieldErrorView(issue: store.issue(for: "abbreviation"))

                    Picker("Unión", selection: $store.draft.unionID) {
                        Text("Selecciona una unión").tag(Int?.none)
                        ForEach(listStore.unions) { union in
                            Text(optionLabel(union.name, isActive: union.isActive))
                                .tag(Int?.some(union.id))
                        }
                    }
                    .onChange(of: store.draft.unionID) { _, _ in
                        store.validate(field: "union_id")
                    }
                    .accessibilityIdentifier("local-fields-form-union")
                    FieldErrorView(issue: store.issue(for: "union_id"))

                    Toggle("Activo", isOn: $store.draft.isActive)
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: localFieldConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(
                localField == nil
                    ? "Nuevo campo local"
                    : "Editar campo local"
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
                    .accessibilityIdentifier("local-fields-form-cancel")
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
                            || listStore.unions.isEmpty
                    )
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("local-fields-form-save")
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
            .accessibilityIdentifier("local-fields-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }

    private func optionLabel(_ name: String, isActive: Bool) -> String {
        isActive ? name : String(localized: "\(name) (inactiva)")
    }
}
