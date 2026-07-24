import SwiftUI

struct ReviewQueueView: View {
    let container: AppContainer

    @State private var queueStore: ReviewQueueStore
    @State private var detailStore: ReviewDetailStore?

    init(container: AppContainer, queueStore: ReviewQueueStore? = nil) {
        self.container = container
        _queueStore = State(initialValue: queueStore ?? ReviewQueueStore(
            repository: container.reviewRepository,
            authorization: container.session.authorization,
            networkAvailability: container.session.networkAvailability
        ))
    }

    var body: some View {
        @Bindable var queueStore = queueStore

        NavigationSplitView {
            VStack(spacing: 0) {
                Section("Tipo de evidencia") {
                    Picker("Tipo de evidencia", selection: $queueStore.typeFilter) {
                        Text("Todas").tag(EvidenceType?.none)
                        Text("Clases").tag(EvidenceType?.some(.class))
                        Text("Honores").tag(EvidenceType?.some(.honor))
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier(EvidenceReviewViewIdentifier.typeFilter)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)

                reviewList
            }
            .navigationTitle("Revisiones")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await queueStore.refresh() }
                    } label: {
                        Label("Actualizar", systemImage: "arrow.clockwise")
                    }
                    .disabled(!queueStore.canRead || container.session.networkAvailability == .offline)
                    .accessibilityLabel("Actualizar revisiones pendientes")
                }
            }
        } detail: {
            if let detailStore {
                ReviewDetailView(store: detailStore) {
                    queueStore.select(nil)
                    self.detailStore = nil
                }
            } else {
                ContentUnavailableView(
                    "Selecciona una revisión",
                    systemImage: "checklist",
                    description: Text("Selecciona una evidencia pendiente para revisar sus archivos e historial.")
                )
            }
        }
        .task {
            guard case .idle = queueStore.state else { return }
            await queueStore.load()
        }
        .onChange(of: queueStore.typeFilter) { _, type in
            Task { await queueStore.setTypeFilter(type) }
        }
        .onChange(of: queueStore.selectedReviewID) { _, reviewID in
            guard let reviewID else {
                detailStore = nil
                return
            }
            detailStore = ReviewDetailStore(
                reviewID: reviewID,
                repository: container.reviewRepository,
                authorization: container.session.authorization,
                networkAvailability: container.session.networkAvailability,
                queueStore: queueStore
            )
        }
        .onChange(of: container.session.authorization) { _, authorization in
            queueStore.synchronize(
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
            detailStore?.synchronize(
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
            if !authorization.canReviewEvidence {
                detailStore = nil
            }
        }
        .onChange(of: container.session.networkAvailability) { _, networkAvailability in
            queueStore.synchronize(
                authorization: container.session.authorization,
                networkAvailability: networkAvailability
            )
            detailStore?.synchronize(
                authorization: container.session.authorization,
                networkAvailability: networkAvailability
            )
        }
    }

    @ViewBuilder
    private var reviewList: some View {
        VStack(spacing: 0) {
            if container.session.networkAvailability == .offline {
                OfflineBanner()
                    .padding(.horizontal)
                    .padding(.top, 8)
            }

            switch queueStore.state {
            case .idle, .loading(previous: nil):
                OperationLoadingView(title: "Cargando revisiones")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .empty:
                OperationEmptyView(
                    title: "No hay revisiones pendientes",
                    message: "No hay evidencia pendiente para el filtro seleccionado.",
                    actionTitle: container.session.networkAvailability == .online ? "Actualizar" : nil,
                    action: container.session.networkAvailability == .online ? { Task { await queueStore.refresh() } } : nil
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .failed(error, previous: nil):
                OperationErrorView(
                    title: "No fue posible cargar las revisiones",
                    error: error,
                    retry: container.session.networkAvailability == .online ? { Task { await queueStore.refresh() } } : nil
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            default:
                List(selection: $queueStore.selectedReviewID) {
                    ForEach(queueStore.reviews) { review in
                        ReviewQueueRow(review: review)
                            .tag(review.id)
                    }
                    Section {
                        HStack {
                            Button("Página anterior") {
                                Task { await queueStore.loadPreviousPage() }
                            }
                            .disabled(!queueStore.hasPreviousPage)
                            .accessibilityIdentifier(EvidenceReviewViewIdentifier.previousPage)
                            Spacer()
                            Text("Página \(queueStore.page)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("Página siguiente") {
                                Task { await queueStore.loadNextPage() }
                            }
                            .disabled(!queueStore.hasNextPage)
                            .accessibilityIdentifier(EvidenceReviewViewIdentifier.nextPage)
                        }
                        .frame(minHeight: 44)
                    }
                }
                .accessibilityIdentifier(EvidenceReviewViewIdentifier.queue)
                .overlay(alignment: .top) {
                    if case .loading(previous: .some) = queueStore.state {
                        ProgressView()
                            .padding(8)
                    }
                }
            }
        }
    }
}

private struct ReviewQueueRow: View {
    let review: EvidenceReviewItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(review.entityName)
                    .font(.headline)
                Spacer()
                Text(EvidenceReviewPresentation.statusLabel(for: review.status))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(review.memberName)
                .font(.subheadline)
            if review.memberIsDeleted {
                Label("Cuenta eliminada", systemImage: "person.crop.circle.badge.xmark")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 12) {
                Label(review.submittedAt?.formatted(date: .abbreviated, time: .shortened) ?? "Sin fecha", systemImage: "calendar")
                Label("\(review.fileCount)", systemImage: "paperclip")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(review.entityName), \(review.memberName), \(review.fileCount) archivos")
        .accessibilityIdentifier(EvidenceReviewViewIdentifier.row(for: review.id))
    }
}
