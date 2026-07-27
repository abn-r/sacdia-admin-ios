import SwiftUI

struct ReviewQueueRow: View {
    let review: EvidenceReviewItem

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: review.id.type == .class ? "book.pages.fill" : "medal.fill")
                .font(.headline)
                .foregroundStyle(Color.sacdiaTextPrimary)
                .frame(width: 42, height: 42)
                .background(rowAccent.opacity(0.26), in: .rect(cornerRadius: DesignTokens.Radius.control))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.small) {
                HStack(alignment: .firstTextBaseline) {
                    Text(review.entityName)
                        .font(.headline)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    ReviewStatusBadge(status: review.status)
                }

                Text(review.memberName)
                    .font(.subheadline)
                    .foregroundStyle(Color.sacdiaTextPrimary)

                if review.memberIsDeleted {
                    Label("Cuenta eliminada", systemImage: "person.crop.circle.badge.xmark")
                        .font(.footnote)
                        .foregroundStyle(Color.sacdiaTextSecondary)
                }

                HStack(spacing: DesignTokens.Spacing.medium) {
                    Label(review.submittedAt?.formatted(date: .abbreviated, time: .shortened) ?? "Sin fecha", systemImage: "calendar")
                    Label("\(review.fileCount)", systemImage: "paperclip")
                }
                .font(.footnote)
                .foregroundStyle(Color.sacdiaTextSecondary)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(review.entityName), \(review.memberName), \(review.fileCount) archivos")
        .accessibilityIdentifier(EvidenceReviewViewIdentifier.row(for: review.id))
    }

    private var rowAccent: Color {
        review.id.type == .class ? .sacdiaGreen : .sacdiaYellow
    }
}
