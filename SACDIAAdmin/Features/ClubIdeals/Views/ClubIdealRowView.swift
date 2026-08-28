import SwiftUI

struct ClubIdealRowView: View {
    let clubIdeal: ClubIdeal

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: clubIdeal.isActive ? "heart.text.square.fill" : "heart.text.square")
                .font(.headline)
                .foregroundStyle(clubIdeal.isActive ? Color.sacdiaYellow : Color.sacdiaCoral)
                .frame(width: 42, height: 42)
                .background(
                    (clubIdeal.isActive ? Color.sacdiaYellow : Color.sacdiaCoral).opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(clubIdeal.name)
                        .font(.headline)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    StatusBadge(isActive: clubIdeal.isActive)
                }
                Text("Orden \(clubIdeal.idealOrder)")
                    .font(.subheadline)
                    .foregroundStyle(Color.sacdiaTextSecondary)
                if let ideal = clubIdeal.ideal, !ideal.isEmpty {
                    Text(ideal)
                        .font(.subheadline)
                        .foregroundStyle(Color.sacdiaTextSecondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(clubIdeal.name), orden \(clubIdeal.idealOrder), \(clubIdeal.isActive ? "activo" : "inactivo")"
        )
    }
}
