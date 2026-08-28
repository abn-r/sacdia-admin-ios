import SwiftUI

struct RelationshipTypeFormView: View {
    let relationshipType: RelationshipType?
    let listStore: RelationshipTypesListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: RelationshipTypeFormStore
    @State private var confirmsDiscard = false

    init(
        relationshipType: RelationshipType?,
        listStore: RelationshipTypesListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.relationshipType = relationshipType
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(
            initialValue: RelationshipTypeFormStore(
                relationshipType: relationshipType,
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

                Section("Datos del tipo de relación") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" {
                                store.validate(field: "name")
                            }
                        }
                        .accessibilityIdentifier("relationship-types-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    TextField("Descripción", text: $store.draft.description, axis: .vertical)
                        .lineLimit(3 ... 6)
                        .accessibilityIdentifier("relationship-types-form-description")

                    Toggle("Activo", isOn: $store.draft.isActive)
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: relationshipTypeConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(
                relationshipType == nil
                    ? "Nuevo tipo de relación"
                    : "Editar tipo de relación"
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
                    .accessibilityIdentifier("relationship-types-form-cancel")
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
                    .accessibilityIdentifier("relationship-types-form-save")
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
                .accessibilityIdentifier("relationship-types-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }
}
