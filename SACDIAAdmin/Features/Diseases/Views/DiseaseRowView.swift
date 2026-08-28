import SwiftUI

struct DiseaseRowView: View {
    let disease: Disease

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: disease.isActive ? "cross.case.fill" : "cross.case.fill")
                .font(.headline)
                .foregroundStyle(disease.isActive ? Color.sacdiaYellow : Color.sacdiaCoral)
                .frame(width: 42, height: 42)
                .background(
                    (disease.isActive ? Color.sacdiaYellow : Color.sacdiaCoral).opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(disease.name)
                        .font(.headline)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    StatusBadge(isActive: disease.isActive)
                }
                if let description = disease.description, !description.isEmpty {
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
            "\(disease.name), \(disease.isActive ? "activo" : "inactivo")"
        )
    }
}
