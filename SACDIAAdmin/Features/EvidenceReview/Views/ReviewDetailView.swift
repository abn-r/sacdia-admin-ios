import SwiftUI

struct ReviewDetailView: View {
    let store: ReviewDetailStore
    let onClose: () -> Void

    @State private var decisionKind: ReviewDecisionKind?

    var body: some View {
        Group {
            if let detail = store.detail {
                detailContent(detail)
            } else {
                detailPlaceholder
            }
        }
        .navigationTitle("Detalle de revisión")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard case .idle = store.detailState else { return }
            await store.load()
        }
        .onChange(of: store.authorization) { _, authorization in
            store.synchronize(authorization: authorization, networkAvailability: store.networkAvailability)
            if !authorization.canReviewEvidence { onClose() }
        }
        .sheet(item: $decisionKind) { kind in
            ReviewDecisionView(store: store, kind: kind)
        }
    }

    @ViewBuilder
    private var detailPlaceholder: some View {
        switch store.detailState {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando evidencia")
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar la evidencia",
                error: error,
                retry: { Task { await store.load() } }
            )
        case .empty:
            OperationEmptyView(
                title: "Evidencia no disponible",
                message: "La evidencia seleccionada ya no está disponible.",
                actionTitle: nil,
                action: nil
            )
        default:
            EmptyView()
        }
    }

    private func detailContent(_ detail: EvidenceReviewDetail) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SacdiaSurface {
                    identitySection(detail)
                }
                SacdiaSurface {
                    evidenceSection(detail)
                }
                ReviewHistoryView(state: store.historyState)

                if case let .failed(error) = store.mutationState {
                    OperationInlineErrorView(error: error, retry: nil, message: nil)
                }
            }
            .padding()
        }
        .background(Color.sacdiaCanvas)
        .safeAreaInset(edge: .bottom) {
            decisionBar
        }
    }

    private func identitySection(_ detail: EvidenceReviewDetail) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(detail.item.entityName)
                .font(.title2.bold())
                .foregroundStyle(Color.sacdiaTextPrimary)
            Text(detail.item.memberName)
                .font(.headline)
            ReviewStatusBadge(status: detail.item.status)
            if detail.item.memberIsDeleted {
                Label("Cuenta eliminada", systemImage: "person.crop.circle.badge.xmark")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let description = detail.item.entityDescription {
                Text(description)
                    .font(.body)
            }
            if let moduleName = detail.item.moduleName {
                Label(moduleName, systemImage: "square.grid.2x2")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let rejectionReason = detail.item.rejectionReason {
                Label(rejectionReason, systemImage: "exclamationmark.bubble")
                    .foregroundStyle(Color.sacdiaError)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(EvidenceReviewViewIdentifier.detail(for: detail.id))
    }

    private func evidenceSection(_ detail: EvidenceReviewDetail) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Evidencia")
                .font(.title3.bold())

            if detail.id.type == .class {
                EvidenceFilesSection(title: "Archivos adjuntos", files: detail.files)
            } else if let packet = detail.honorReviewPacket {
                HonorReviewPacketView(packet: packet)
            }

            if !store.hasPresentedEvidence {
                Button("Marqué toda la evidencia como revisada") {
                    store.markEvidencePresented()
                }
                .buttonStyle(.bordered)
                .tint(Color.sacdiaNavy)
                .frame(minHeight: 44)
                .accessibilityHint("Habilita las decisiones de aprobación o rechazo")
                .accessibilityIdentifier(EvidenceReviewViewIdentifier.markEvidencePresented)
            }
        }
    }

    @ViewBuilder
    private var decisionBar: some View {
        if store.hasPresentedEvidence {
            VStack(spacing: 8) {
                if store.networkAvailability == .offline {
                    OfflineBanner()
                }
                HStack {
                    Button("Rechazar") {
                        decisionKind = .reject
                    }
                    .buttonStyle(.bordered)
                    .tint(Color.sacdiaError)
                    .disabled(!store.canMakeDecision)
                    .accessibilityIdentifier(EvidenceReviewViewIdentifier.reject)
                    Spacer()
                    Button("Aprobar") {
                        decisionKind = .approve
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.sacdiaNavy)
                    .disabled(!store.canMakeDecision)
                    .accessibilityIdentifier(EvidenceReviewViewIdentifier.approve)
                }
                .frame(minHeight: 44)
                .padding(.horizontal)
            }
            .padding(.vertical, 8)
            .background(.bar)
        }
    }
}

private struct EvidenceFilesSection: View {
    let title: LocalizedStringKey
    let files: [EvidenceFile]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            if uniqueFiles.isEmpty {
                Text("No hay archivos adjuntos.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(uniqueFiles) { file in
                    SecureEvidenceFileRow(file: file)
                }
            }
        }
    }

    private var uniqueFiles: [EvidenceFile] {
        var identifiers = Set<Int>()
        return files.filter { identifiers.insert($0.id).inserted }
    }
}

private struct HonorReviewPacketView: View {
    let packet: HonorReviewPacket

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(packet.honorName)
                .font(.title3.weight(.semibold))
            ProgressView(value: packet.progress.percentage, total: 100) {
                Text("Progreso de requisitos")
            } currentValueLabel: {
                Text("\(packet.progress.completedCount) de \(packet.progress.totalRequirements)")
            }
            .tint(Color.sacdiaGreen)
            .accessibilityLabel("Progreso de requisitos: \(packet.progress.completedCount) de \(packet.progress.totalRequirements)")

            if let completedFormatFile = packet.completedFormatFile {
                EvidenceFilesSection(title: "Formato completado", files: [completedFormatFile])
            }
            EvidenceFilesSection(title: "Archivos generales", files: packet.generalFiles)
            if packet.requirements.isEmpty, !packet.requirementFiles.isEmpty {
                EvidenceFilesSection(title: "Evidencias por requisito", files: packet.requirementFiles)
            }
            ForEach(packet.requirements) { requirement in
                VStack(alignment: .leading, spacing: 8) {
                    Text(requirement.displayLabel ?? "Requisito \(requirement.number)")
                        .font(.headline)
                    Text(requirement.text)
                    if let textResponse = requirement.textResponse {
                        Text(textResponse)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    EvidenceFilesSection(title: "Evidencias del requisito", files: requirement.evidences)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct SecureEvidenceFileRow: View {
    let file: EvidenceFile
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            guard file.url.scheme?.lowercased() == "https", file.url.host?.isEmpty == false else { return }
            openURL(file.url)
        } label: {
            Label(file.name, systemImage: "doc")
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .tint(Color.sacdiaNavy)
        .accessibilityLabel("Abrir archivo \(file.name)")
        .accessibilityHint("La aplicación no guarda una copia local del archivo.")
    }
}
