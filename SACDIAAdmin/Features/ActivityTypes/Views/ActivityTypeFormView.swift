import SwiftUI

struct ActivityTypeFormView: View {
    let activityType: ActivityType?
    let listStore: ActivityTypesListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: ActivityTypeFormStore
    @State private var confirmsDiscard = false

    init(
        activityType: ActivityType?,
        listStore: ActivityTypesListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.activityType = activityType
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(
            initialValue: ActivityTypeFormStore(
                activityType: activityType,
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

                Section("Datos del tipo de actividad") {
                    TextField("Código", text: $store.draft.code)
                        .focused($focusedField, equals: "code")
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .onChange(of: focusedField) { _, value in
                            if value != "code" {
                                store.validate(field: "code")
                            }
                        }
                        .accessibilityIdentifier("activity-types-form-code")
                    FieldErrorView(issue: store.issue(for: "code"))

                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" {
                                store.validate(field: "name")
                            }
                        }
                        .accessibilityIdentifier("activityTypes-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    TextField("Descripción", text: $store.draft.description, axis: .vertical)
                        .lineLimit(3 ... 6)
                        .accessibilityIdentifier("activityTypes-form-description")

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
                        .accessibilityIdentifier("activityTypes-translations-\(translation.locale)")
                    }
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: activityTypeConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(
                activityType == nil
                    ? "Nuevo tipo de actividad"
                    : "Editar tipo de actividad"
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
                    .accessibilityIdentifier("activityTypes-form-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task { @MainActor in
                            if await store.save() {
                                await onSaved()
                                dismiss()
                            } else {
                                focusedField = store.issues.first?.field
                            }
                        }
                    }
                    .disabled(store.mutationState == .saving)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("activityTypes-form-save")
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
                .accessibilityIdentifier("activityTypes-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }
}
