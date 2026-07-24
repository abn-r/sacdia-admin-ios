import SwiftUI

struct ReviewHistoryView: View {
    let state: LoadState<[EvidenceReviewHistoryEntry]>

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Historial")
                .font(.title3.weight(.semibold))
            switch state {
            case .idle, .loading(previous: nil):
                ProgressView("Cargando historial")
            case .empty:
                Text("No hay eventos registrados.")
                    .foregroundStyle(.secondary)
            case let .failed(error, previous: nil):
                OperationInlineErrorView(error: error, retry: nil, message: "No fue posible cargar el historial.")
            case let .loaded(entries), let .loading(previous: .some(entries)), let .failed(_, previous: .some(entries)):
                ForEach(entries) { entry in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(EvidenceReviewPresentation.actionLabel(for: entry.action))
                            .font(.headline)
                        Text(entry.performedByName ?? "Sistema")
                            .font(.subheadline)
                        Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        if let comment = entry.comment {
                            Text(comment)
                                .font(.body)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(EvidenceReviewViewIdentifier.history(for: entry.id))
                }
            }
        }
    }
}
