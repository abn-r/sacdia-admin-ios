import SwiftUI

struct DistrictRowView: View {
    let district: District
    let localFieldName: String

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: "square.grid.2x2")
                .font(.headline)
                .foregroundStyle(Color.sacdiaTextPrimary)
                .frame(width: 42, height: 42)
                .background(
                    Color.sacdiaNavy.opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(district.name)
                        .font(.headline)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    StatusBadge(isActive: district.isActive)
                }

                Label(localFieldName, systemImage: "map")
                    .font(.footnote)
                    .foregroundStyle(Color.sacdiaTextSecondary)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(district.name), \(localFieldName), \(district.isActive ? "activo" : "inactivo")"
        )
    }
}
