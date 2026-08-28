import SwiftUI

struct MedicineRowView: View {
    let medicine: Medicine

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: medicine.isActive ? "pills.fill" : "pills.fill")
                .font(.headline)
                .foregroundStyle(medicine.isActive ? Color.sacdiaYellow : Color.sacdiaCoral)
                .frame(width: 42, height: 42)
                .background(
                    (medicine.isActive ? Color.sacdiaYellow : Color.sacdiaCoral).opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(medicine.name)
                        .font(.headline)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    StatusBadge(isActive: medicine.isActive)
                }
                if let description = medicine.description, !description.isEmpty {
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
            "\(medicine.name), \(medicine.isActive ? "activo" : "inactivo")"
        )
    }
}
