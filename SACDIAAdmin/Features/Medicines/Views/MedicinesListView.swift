import SwiftUI

struct MedicinesListView: View {
    @Bindable var store: MedicinesListStore
    let onCreate: () -> Void

    var body: some View {
        content
            .background(Color.sacdiaCanvas)
            .navigationTitle("Medicamentos")
            .searchable(text: $store.query.text, prompt: "Buscar por nombre o descripción")
            .accessibilityIdentifier("medicines-screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Agregar medicamento", systemImage: "plus", action: onCreate)
                        .disabled(!store.canCreate)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("medicines-add")
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando medicamentos…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay medicamentos",
                message: "No hay medicamentos disponibles para mostrar.",
                actionTitle: store.canCreate ? "Agregar medicamento" : nil,
                action: store.canCreate ? onCreate : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar los medicamentos."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar los medicamentos",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedMedicineID) {
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredMedicines) { medicine in
                    MedicineRowView(medicine: medicine)
                        .tag(medicine.id)
                        .accessibilityIdentifier("medicines-row-\(medicine.id)")
                }
                if !store.medicines.isEmpty, store.filteredMedicines.isEmpty {
                    ContentUnavailableView(
                        "Sin resultados",
                        systemImage: "magnifyingglass",
                        description: Text("Prueba con otro nombre o descripción.")
                    )
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .accessibilityIdentifier("medicines-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }
}
