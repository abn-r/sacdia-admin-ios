import SwiftUI

struct FinanceCategoryFormView: View {
    let financeCategory: FinanceCategory?
    let listStore: FinanceCategoriesListStore
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: FinanceCategoryFormStore
    @State private var confirmsDiscard = false

    init(
        financeCategory: FinanceCategory?,
        listStore: FinanceCategoriesListStore,
        onSaved: @escaping () async -> Void
    ) {
        self.financeCategory = financeCategory
        self.listStore = listStore
        self.onSaved = onSaved
        _store = State(
            initialValue: FinanceCategoryFormStore(
                financeCategory: financeCategory,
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

                Section("Datos de la categoría") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.words)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" { store.validate(field: "name") }
                        }
                        .accessibilityIdentifier("financeCategories-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    Picker("Tipo", selection: $store.draft.type) {
                        ForEach(FinanceCategoryType.allCases, id: \.rawValue) { type in
                            Label(type.title, systemImage: type.systemImage).tag(type.rawValue)
                        }
                    }
                    .accessibilityIdentifier("financeCategories-form-type")
                    FieldErrorView(issue: store.issue(for: "type"))

                    TextField("Descripción", text: $store.draft.description, axis: .vertical)
                        .lineLimit(3 ... 6)
                        .accessibilityIdentifier("financeCategories-form-description")

                    TextField("Icono (opcional)", text: iconBinding)
                        .focused($focusedField, equals: "icon")
                        .keyboardType(.numberPad)
                        .onChange(of: focusedField) { _, value in
                            if value != "icon" { store.validate(field: "icon") }
                        }
                        .accessibilityIdentifier("financeCategories-form-icon")
                    FieldErrorView(issue: store.issue(for: "icon"))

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
                        .accessibilityIdentifier("financeCategories-translations-\(translation.locale)")
                    }
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: financeCategoryConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(financeCategory == nil ? "Nueva categoría" : "Editar categoría")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        if store.isDirty { confirmsDiscard = true } else { dismiss() }
                    }
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("financeCategories-form-cancel")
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
                    .accessibilityIdentifier("financeCategories-form-save")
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
                .accessibilityIdentifier("financeCategories-dirty-discard")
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
