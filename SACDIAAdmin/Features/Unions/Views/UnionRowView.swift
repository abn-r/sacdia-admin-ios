import SwiftUI

struct UnionRowView: View {
    let union: Union
    let countryName: String
    let divisionName: String

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: "point.3.connected.trianglepath.dotted")
                .font(.headline)
                .foregroundStyle(Color.sacdiaTextPrimary)
                .frame(width: 42, height: 42)
                .background(
                    Color.sacdiaYellow.opacity(0.28),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(union.name)
                        .font(.headline)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    StatusBadge(isActive: union.isActive)
                }

                Text(union.abbreviation)
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.sacdiaTextSecondary)

                Label(countryName, systemImage: "globe.americas")
                Label(divisionName, systemImage: "building.columns")
            }
            .font(.footnote)
            .foregroundStyle(Color.sacdiaTextSecondary)
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(union.name), \(union.abbreviation), \(countryName), \(divisionName), \(union.isActive ? "activa" : "inactiva")"
        )
    }
}
