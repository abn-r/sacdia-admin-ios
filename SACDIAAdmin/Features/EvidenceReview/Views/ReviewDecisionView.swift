import SwiftUI

enum ReviewDecisionKind: String, Identifiable {
    case approve
    case reject

    var id: String { rawValue }
}

struct ReviewDecisionView: View {
    let store: ReviewDetailStore
    let kind: ReviewDecisionKind

    @Environment(\.dismiss) private var dismiss
    @State private var comments = ""
    @State private var reason = ""
    @State private var showsConfirmation = false
    @State private var completed = false

    var body: some View {
        NavigationStack {
            Group {
                if completed {
                    ContentUnavailableView(
                        "Decisión registrada",
                        systemImage: "checkmark.circle",
                        description: Text("El servidor confirmó la actualización de la revisión.")
                    )
                    .accessibilityIdentifier(EvidenceReviewViewIdentifier.decisionResult)
                } else {
                    Form {
                        Section(kind == .approve ? "Comentario opcional" : "Motivo de rechazo") {
                            if kind == .approve {
                                TextField("Comentario de aprobación", text: $comments, axis: .vertical)
                                    .lineLimit(3...6)
                                    .accessibilityIdentifier(EvidenceReviewViewIdentifier.approvalComments)
                                Text("\(comments.trimmingCharacters(in: .whitespacesAndNewlines).count) de 500")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            } else {
                                TextField("Motivo de rechazo", text: $reason, axis: .vertical)
                                    .lineLimit(3...8)
                                    .accessibilityIdentifier(EvidenceReviewViewIdentifier.rejectionReason)
                                Text("\(reason.trimmingCharacters(in: .whitespacesAndNewlines).count) de 1000")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if case let .failed(error) = store.mutationState {
                            Section {
                                OperationInlineErrorView(error: error, retry: nil, message: nil)
                            }
                        }

                        Section {
                            Button(kind == .approve ? "Continuar con aprobación" : "Continuar con rechazo") {
                                let accepted = kind == .approve
                                    ? store.requestApproval(comments: comments)
                                    : store.requestRejection(reason: reason)
                                showsConfirmation = accepted
                            }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .disabled(store.mutationState == .saving)
                        }
                    }
                }
            }
            .navigationTitle(kind == .approve ? "Aprobar evidencia" : "Rechazar evidencia")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(completed ? "Cerrar" : "Cancelar") {
                        if !completed {
                            store.cancelDecision()
                        }
                        dismiss()
                    }
                }
            }
            .confirmationDialog(
                kind == .approve ? "¿Aprobar esta evidencia?" : "¿Rechazar esta evidencia?",
                isPresented: $showsConfirmation,
                titleVisibility: .visible
            ) {
                Button(kind == .approve ? "Aprobar" : "Rechazar", role: kind == .reject ? .destructive : nil) {
                    Task {
                        if await store.confirmDecision() {
                            completed = true
                        }
                    }
                }
                .accessibilityIdentifier(EvidenceReviewViewIdentifier.confirmDecision)
                Button("Cancelar", role: .cancel) {
                    store.cancelDecision()
                }
            } message: {
                Text("Esta decisión se enviará al servidor y no se puede deshacer desde esta pantalla.")
            }
            .overlay {
                if store.mutationState == .saving {
                    ProgressView("Guardando decisión…")
                        .padding()
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityLabel("Guardando decisión")
                    }
            }
            .onDisappear {
                guard completed else { return }
                Task {
                    await store.finalizeConfirmedDecision()
                }
            }
        }
    }
}
