import SwiftUI

struct UnionFormView: View {
    let union: Union?
    let listStore: UnionsListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: UnionFormStore
    @State private var confirmsDiscard = false

    init(
        union: Union?,
        listStore: UnionsListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.union = union
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(
            initialValue: UnionFormStore(
                union: union,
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
                            message: String(localized: "No fue posible cargar países y divisiones.")
                        )
                    }
                }

                Section("Datos de la unión") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" {
                                store.validate(field: "name")
                            }
                        }
                        .accessibilityIdentifier("unions-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    TextField("Abreviatura", text: $store.draft.abbreviation)
                        .focused($focusedField, equals: "abbreviation")
                        .textInputAutocapitalization(.characters)
                        .onChange(of: focusedField) { _, value in
                            if value != "abbreviation" {
                                store.validate(field: "abbreviation")
                            }
                        }
                        .accessibilityIdentifier("unions-form-abbreviation")
                    FieldErrorView(issue: store.issue(for: "abbreviation"))

                    Picker("País", selection: $store.draft.countryID) {
                        Text("Selecciona un país").tag(Int?.none)
                        ForEach(listStore.countries) { country in
                            Text(optionLabel(country.name, isActive: country.isActive))
                                .tag(Int?.some(country.id))
                        }
                    }
                    .onChange(of: store.draft.countryID) { _, _ in
                        store.validate(field: "country_id")
                    }
                    .accessibilityIdentifier("unions-form-country")
                    FieldErrorView(issue: store.issue(for: "country_id"))

                    Picker("División", selection: $store.draft.divisionID) {
                        Text("Selecciona una división").tag(Int?.none)
                        ForEach(listStore.divisions) { division in
                            Text(optionLabel(division.name, isActive: division.isActive))
                                .tag(Int?.some(division.id))
                        }
                    }
                    .onChange(of: store.draft.divisionID) { _, _ in
                        store.validate(field: "division_id")
                    }
                    .accessibilityIdentifier("unions-form-division")
                    FieldErrorView(issue: store.issue(for: "division_id"))

                    Toggle("Activa", isOn: $store.draft.isActive)
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: unionConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(union == nil ? "Nueva unión" : "Editar unión")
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
                    .accessibilityIdentifier("unions-form-cancel")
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
                            || listStore.countries.isEmpty
                            || listStore.divisions.isEmpty
                    )
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("unions-form-save")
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
            .accessibilityIdentifier("unions-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }

    private func optionLabel(_ name: String, isActive: Bool) -> String {
        isActive ? name : String(localized: "\(name) (inactivo)")
    }
}
