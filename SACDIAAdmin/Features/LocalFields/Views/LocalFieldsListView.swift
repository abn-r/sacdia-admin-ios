import SwiftUI

struct LocalFieldsListView: View {
    @Bindable var store: LocalFieldsListStore
    let onCreate: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if store.canLoadLookups {
                filters
            }
            content
        }
        .background(Color.sacdiaCanvas)
        .navigationTitle("Campos locales")
        .searchable(text: $store.query.text, prompt: "Buscar por nombre o abreviatura")
        .accessibilityIdentifier("local-fields-screen")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Agregar campo local", systemImage: "plus", action: onCreate)
                    .disabled(!store.canCreate)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("local-fields-add")
            }
        }
    }

    private var filters: some View {
        SacdiaSurface {
            Picker("Unión", selection: unionFilter) {
                Text("Todas las uniones").tag(Int?.none)
                ForEach(store.unions) { union in
                    Text(optionLabel(union.name, isActive: union.isActive))
                        .tag(Int?.some(union.id))
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("local-fields-union-filter")
        }
        .padding(.horizontal, DesignTokens.screenMargin)
        .padding(.vertical, DesignTokens.Spacing.small)
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando campos locales…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay campos locales",
                message: store.filters.unionID == nil
                    ? "No hay campos locales disponibles para mostrar."
                    : "No hay campos locales para la unión seleccionada.",
                actionTitle: store.filters.unionID == nil && store.canCreate
                    ? "Agregar campo local"
                    : nil,
                action: store.filters.unionID == nil && store.canCreate
                    ? onCreate
                    : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar los campos locales."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar los campos locales",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedLocalFieldID) {
                if let lookupError = store.lookupError {
                    OperationInlineErrorView(
                        error: lookupError,
                        retry: { Task { await store.load() } },
                        message: String(localized: "No fue posible cargar las uniones.")
                    )
                }
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredLocalFields) { localField in
                    LocalFieldRowView(
                        localField: localField,
                        unionName: store.unionName(for: localField.unionID)
                    )
                    .tag(localField.id)
                    .accessibilityIdentifier("local-fields-row-\(localField.id)")
                }
                if !store.localFields.isEmpty, store.filteredLocalFields.isEmpty {
                    ContentUnavailableView(
                        "Sin resultados",
                        systemImage: "magnifyingglass",
                        description: Text("Prueba con otro nombre o abreviatura.")
                    )
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .accessibilityIdentifier("local-fields-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }

    private var unionFilter: Binding<Int?> {
        Binding(
            get: { store.filters.unionID },
            set: { value in Task { await store.setUnionFilter(value) } }
        )
    }

    private func optionLabel(_ name: String, isActive: Bool) -> String {
        isActive ? name : String(localized: "\(name) (inactiva)")
    }
}
