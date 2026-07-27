import SwiftUI

struct LocalFieldRowView: View {
    let localField: LocalField
    let unionName: String

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: "map")
                .font(.headline)
                .foregroundStyle(Color.sacdiaTextPrimary)
                .frame(width: 42, height: 42)
                .background(
                    Color.sacdiaCoral.opacity(0.16),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(localField.name)
                        .font(.headline)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    StatusBadge(isActive: localField.isActive)
                }

                Text(localField.abbreviation)
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.sacdiaTextSecondary)

                Label(unionName, systemImage: "point.3.connected.trianglepath.dotted")
                    .font(.footnote)
                    .foregroundStyle(Color.sacdiaTextSecondary)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(localField.name), \(localField.abbreviation), \(unionName), \(localField.isActive ? "activo" : "inactivo")"
        )
    }
}
