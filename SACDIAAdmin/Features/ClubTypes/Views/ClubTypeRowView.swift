import SwiftUI

struct ClubTypeRowView: View {
    let clubType: ClubType

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: clubType.isActive ? "person.3.fill" : "person.3")
                .font(.headline)
                .foregroundStyle(clubType.isActive ? Color.sacdiaYellow : Color.sacdiaCoral)
                .frame(width: 42, height: 42)
                .background(
                    (clubType.isActive ? Color.sacdiaYellow : Color.sacdiaCoral).opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            HStack(alignment: .firstTextBaseline) {
                Text(clubType.name)
                    .font(.headline)
                    .foregroundStyle(Color.sacdiaTextPrimary)
                Spacer()
                StatusBadge(isActive: clubType.isActive)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(clubType.name), \(clubType.isActive ? "activo" : "inactivo")"
        )
    }
}
