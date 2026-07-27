import SwiftUI

struct ChurchFormView: View {
    let church: Church?
    let listStore: ChurchesListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: ChurchFormStore
    @State private var confirmsDiscard = false

    init(
        church: Church?,
        listStore: ChurchesListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.church = church
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(
            initialValue: ChurchFormStore(
                church: church,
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
                                localized: "No fue posible cargar los distritos."
                            )
                        )
                    }
                }

                Section("Datos de la iglesia") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" {
                                store.validate(field: "name")
                            }
                        }
                        .accessibilityIdentifier("churches-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    Picker(
                        "Distrito",
                        selection: $store.draft.districtID
                    ) {
                        Text("Selecciona un distrito").tag(Int?.none)
                        ForEach(listStore.districts) { district in
                            Text(
                                optionLabel(
                                    district.name,
                                    isActive: district.isActive
                                )
                            )
                            .tag(Int?.some(district.id))
                        }
                    }
                    .onChange(of: store.draft.districtID) { _, _ in
                        store.validate(field: "district_id")
                    }
                    .accessibilityIdentifier("churches-form-district")
                    FieldErrorView(issue: store.issue(for: "district_id"))

                    Toggle("Activo", isOn: $store.draft.isActive)
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: churchConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(
                church == nil
                    ? "Nueva iglesia"
                    : "Editar iglesia"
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
                    .accessibilityIdentifier("churches-form-cancel")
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
                            || listStore.districts.isEmpty
                    )
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("churches-form-save")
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
            .accessibilityIdentifier("churches-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }

    private func optionLabel(_ name: String, isActive: Bool) -> String {
        isActive ? name : String(localized: "\(name) (inactivo)")
    }
}
