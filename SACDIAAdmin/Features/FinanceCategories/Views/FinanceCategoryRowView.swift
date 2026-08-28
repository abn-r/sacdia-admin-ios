import SwiftUI

struct FinanceCategoryRowView: View {
    let financeCategory: FinanceCategory

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: financeCategory.type == FinanceCategoryType.income.rawValue
                ? "arrow.down.circle.fill"
                : "arrow.up.circle.fill")
                .font(.headline)
                .foregroundStyle(financeCategory.type == FinanceCategoryType.income.rawValue
                    ? Color.sacdiaGreen
                    : Color.sacdiaCoral)
                .frame(width: 42, height: 42)
                .background(
                    (financeCategory.type == FinanceCategoryType.income.rawValue
                        ? Color.sacdiaGreen
                        : Color.sacdiaCoral).opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                        Text(financeCategory.name)
                            .font(.headline)
                            .foregroundStyle(Color.sacdiaTextPrimary)
                        Text(financeCategory.typeTitle)
                            .font(.subheadline)
                            .foregroundStyle(Color.sacdiaTextSecondary)
                    }
                    Spacer()
                    StatusBadge(isActive: financeCategory.isActive)
                }
                if let description = financeCategory.description, !description.isEmpty {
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
            "\(financeCategory.name), \(financeCategory.typeTitle), icono \(financeCategory.icon), \(financeCategory.isActive ? "activo" : "inactivo")"
        )
    }
}
