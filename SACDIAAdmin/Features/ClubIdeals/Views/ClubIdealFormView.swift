import SwiftUI

struct ClubIdealFormView: View {
    let clubIdeal: ClubIdeal?
    let listStore: ClubIdealsListStore
    let clubTypeOptions: [ClubIdealClubTypeOption]
    let onRetryClubTypes: () async -> Void
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: String?
    @State private var store: ClubIdealFormStore
    @State private var confirmsDiscard = false
    @State private var isRetryingClubTypes = false

    init(
        clubIdeal: ClubIdeal?,
        listStore: ClubIdealsListStore,
        clubTypeOptions: [ClubIdealClubTypeOption] = [],
        onRetryClubTypes: @escaping () async -> Void = {},
        onSaved: @escaping () async -> Void
    ) {
        self.clubIdeal = clubIdeal
        self.listStore = listStore
        self.clubTypeOptions = clubTypeOptions
        self.onRetryClubTypes = onRetryClubTypes
        self.onSaved = onSaved
        _store = State(
            initialValue: ClubIdealFormStore(
                clubIdeal: clubIdeal,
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

                Section("Datos del ideal de club") {
                    TextField("Nombre", text: $store.draft.name)
                        .focused($focusedField, equals: "name")
                        .textInputAutocapitalization(.sentences)
                        .onChange(of: focusedField) { _, value in
                            if value != "name" {
                                store.validate(field: "name")
                            }
                        }
                        .accessibilityIdentifier("club-ideals-form-name")
                    FieldErrorView(issue: store.issue(for: "name"))

                    Picker("Tipo de club", selection: $store.draft.clubTypeID) {
                        if let clubTypeID = store.draft.clubTypeID,
                           clubIdeal != nil,
                           !clubTypeOptions.contains(where: { $0.id == clubTypeID }) {
                            Text("ID \(clubTypeID)").tag(Int?.some(clubTypeID))
                        }
                        Text("Selecciona un tipo de club").tag(Int?.none)
                        ForEach(clubTypeOptions) { clubType in
                            Text(clubType.isActive ? clubType.name : "\(clubType.name) (inactivo)")
                                .tag(Int?.some(clubType.id))
                        }
                    }
                    .disabled(clubIdeal != nil)
                    .onChange(of: store.draft.clubTypeID) { _, _ in
                        store.validate(field: "club_type_id")
                    }
                    .accessibilityIdentifier("club-ideals-form-club-type")
                    FieldErrorView(issue: store.issue(for: "club_type_id"))

                    TextField(
                        "Orden",
                        value: $store.draft.idealOrder,
                        format: .number
                    )
                    .focused($focusedField, equals: "ideal_order")
                    .keyboardType(.numberPad)
                    .onChange(of: focusedField) { _, value in
                        if value != "ideal_order" {
                            store.validate(field: "ideal_order")
                        }
                    }
                    .accessibilityIdentifier("club-ideals-form-order")
                    FieldErrorView(issue: store.issue(for: "ideal_order"))

                    TextEditor(text: $store.draft.ideal)
                        .frame(minHeight: 120)
                        .accessibilityLabel("Texto del ideal")
                        .accessibilityIdentifier("club-ideals-form-ideal")
                    FieldErrorView(issue: store.issue(for: "ideal"))

                    Toggle("Activo", isOn: $store.draft.isActive)
                }

                if clubIdeal == nil, clubTypeOptions.isEmpty {
                    Section {
                        ContentUnavailableView(
                            "Faltan tipos de club",
                            systemImage: "person.3",
                            description: Text("Carga Tipos de club antes de crear un ideal.")
                        )
                        Button("Reintentar carga", systemImage: "arrow.clockwise") {
                            Task { @MainActor in
                                isRetryingClubTypes = true
                                await onRetryClubTypes()
                                isRetryingClubTypes = false
                            }
                        }
                        .disabled(isRetryingClubTypes || listStore.networkAvailability == .offline)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("club-ideals-retry-club-types")
                    }
                }

                if case let .failed(error) = store.mutationState {
                    Section {
                        OperationInlineErrorView(
                            error: error,
                            retry: nil,
                            message: clubIdealConflictMessage(error)
                        )
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .tint(Color.sacdiaCoral)
            .navigationTitle(clubIdeal == nil ? "Nuevo ideal de club" : "Editar ideal de club")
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
                    .accessibilityIdentifier("club-ideals-form-cancel")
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
                            || (clubIdeal == nil && clubTypeOptions.isEmpty)
                    )
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("club-ideals-form-save")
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
                .accessibilityIdentifier("club-ideals-dirty-discard")
            Button("Seguir editando", role: .cancel) {}
        }
    }
}
