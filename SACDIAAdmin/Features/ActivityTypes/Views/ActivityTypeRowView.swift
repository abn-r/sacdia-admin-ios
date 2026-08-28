import SwiftUI

struct ActivityTypeRowView: View {
    let activityType: ActivityType

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.headline)
                .foregroundStyle(activityType.isActive ? Color.sacdiaYellow : Color.sacdiaCoral)
                .frame(width: 42, height: 42)
                .background(
                    (activityType.isActive ? Color.sacdiaYellow : Color.sacdiaCoral).opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                        Text(activityType.name)
                            .font(.headline)
                            .foregroundStyle(Color.sacdiaTextPrimary)
                        Text(activityType.code)
                            .font(.caption.monospaced())
                            .foregroundStyle(Color.sacdiaTextSecondary)
                    }
                    Spacer()
                    StatusBadge(isActive: activityType.isActive)
                }
                if let description = activityType.description, !description.isEmpty {
                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(Color.sacdiaTextSecondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(activityType.name), código \(activityType.code), \(activityType.isActive ? "activo" : "inactivo")"
        )
    }
}
