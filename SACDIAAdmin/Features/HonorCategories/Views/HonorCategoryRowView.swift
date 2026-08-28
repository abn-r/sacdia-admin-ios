import SwiftUI

struct HonorCategoryRowView: View {
    let honorCategory: HonorCategory

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: "medal.fill")
                .font(.headline)
                .foregroundStyle(honorCategory.isActive ? Color.sacdiaYellow : Color.sacdiaCoral)
                .frame(width: 42, height: 42)
                .background(
                    (honorCategory.isActive ? Color.sacdiaYellow : Color.sacdiaCoral).opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(honorCategory.name)
                        .font(.headline)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    StatusBadge(isActive: honorCategory.isActive)
                }
                if let description = honorCategory.description, !description.isEmpty {
                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(Color.sacdiaTextSecondary)
                        .lineLimit(2)
                }
                Text("\(honorCategory.honorsCount) honores")
                    .font(.footnote)
                    .foregroundStyle(Color.sacdiaTextSecondary)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(honorCategory.name), \(honorCategory.honorsCount) honores, \(honorCategory.isActive ? "activo" : "inactivo")"
        )
    }
}
