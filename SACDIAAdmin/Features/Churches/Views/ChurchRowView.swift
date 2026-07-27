import SwiftUI

struct ChurchRowView: View {
    let church: Church
    let districtName: String

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: church.isActive ? "building.2.fill" : "building.2")
                .font(.headline)
                .foregroundStyle(
                    church.isActive
                        ? Color.sacdiaGreen
                        : Color.sacdiaCoral
                )
                .frame(width: 42, height: 42)
                .background(
                    (church.isActive
                        ? Color.sacdiaGreen
                        : Color.sacdiaCoral
                    ).opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(church.name)
                        .font(.headline)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    StatusBadge(isActive: church.isActive)
                }

                Label(districtName, systemImage: "square.grid.2x2")
                    .font(.footnote)
                    .foregroundStyle(Color.sacdiaTextSecondary)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(church.name), \(districtName), \(church.isActive ? "activo" : "inactivo")"
        )
    }
}
