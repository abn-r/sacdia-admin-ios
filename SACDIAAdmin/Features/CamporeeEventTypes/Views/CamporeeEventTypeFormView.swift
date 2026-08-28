import SwiftUI

struct CamporeeEventTypeFormView: View {
    let camporeeEventType: CamporeeEventType?
    let listStore: CamporeeEventTypesListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: CamporeeEventTypeFormStore
    @State private var confirmsDiscard = false

    init(
        camporeeEventType: CamporeeEventType?,
        listStore: CamporeeEventTypesListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.camporeeEventType = camporeeEventType
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(
            initialValue: CamporeeEventTypeFormStore(
                camporeeEventType: camporeeEventType,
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

                Section("Datos del tipo de evento de camporee") {
                    TextField("Código", text: $store.draft.code)
                        .focused($focusedField, equals: "code")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onChange(of: focusedField) { _, value in
                            if value != "code" {
                                store.validate(field: "code")
                            }
                        }
                        .accessibilityIdentifier("camporee-event-types-form-code")
                    FieldErrorView(issue: store.issue(for: "code"))

                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" {
                                store.validate(field: "name")
                            }
                        }
                        .accessibilityIdentifier("camporeeEventTypes-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    TextField("Descripción", text: $store.draft.description, axis: .vertical)
                        .lineLimit(3 ... 6)
                        .accessibilityIdentifier("camporeeEventTypes-form-description")

                    Stepper {
                        LabeledContent("Orden de visualización", value: "\(store.draft.displayOrder ?? 0)")
                    } onIncrement: {
                        store.draft.displayOrder = (store.draft.displayOrder ?? 0) + 1
                    } onDecrement: {
                        let current = store.draft.displayOrder ?? 0
                        guard current > 0 else { return }
                        store.draft.displayOrder = current - 1
                    }
                    .accessibilityIdentifier("camporeeEventTypes-form-display-order")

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
                        .accessibilityIdentifier("camporeeEventTypes-translations-\(translation.locale)")
                    }
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: camporeeEventTypeConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(
                camporeeEventType == nil
                    ? "Nuevo tipo de evento de camporee"
                    : "Editar tipo de evento de camporee"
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
                    .accessibilityIdentifier("camporeeEventTypes-form-cancel")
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
                    .accessibilityIdentifier("camporeeEventTypes-form-save")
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
                .accessibilityIdentifier("camporeeEventTypes-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }
}
