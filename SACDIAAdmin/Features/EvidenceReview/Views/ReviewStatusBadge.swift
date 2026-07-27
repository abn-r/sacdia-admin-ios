import SwiftUI

struct ReviewStatusBadge: View {
    let status: String

    var body: some View {
        Label(EvidenceReviewPresentation.statusLabel(for: status), systemImage: symbolName)
            .font(.caption.bold())
            .foregroundStyle(Color.sacdiaTextPrimary)
            .padding(.horizontal, DesignTokens.Spacing.small)
            .padding(.vertical, DesignTokens.Spacing.xSmall)
            .background(accent.opacity(0.22), in: .capsule)
            .overlay {
                Capsule()
                    .stroke(accent.opacity(0.5))
            }
    }

    private var accent: Color {
        switch status.uppercased() {
        case "VALIDATED", "APPROVED":
            .sacdiaGreen
        case "REJECTED":
            .sacdiaCoral
        case "IN_PROGRESS":
            .sacdiaNavy
        default:
            .sacdiaYellow
        }
    }

    private var symbolName: String {
        switch status.uppercased() {
        case "VALIDATED", "APPROVED":
            "checkmark.circle.fill"
        case "REJECTED":
            "xmark.circle.fill"
        case "IN_PROGRESS":
            "clock.fill"
        default:
            "tray.and.arrow.down.fill"
        }
    }
}
