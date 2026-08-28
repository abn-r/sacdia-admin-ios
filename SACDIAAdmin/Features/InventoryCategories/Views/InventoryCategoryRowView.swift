import SwiftUI

struct InventoryCategoryRowView: View {
    let inventoryCategory: InventoryCategory

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: "shippingbox.fill")
                .font(.headline)
                .foregroundStyle(inventoryCategory.isActive ? Color.sacdiaGreen : Color.sacdiaCoral)
                .frame(width: 42, height: 42)
                .background((inventoryCategory.isActive ? Color.sacdiaGreen : Color.sacdiaCoral).opacity(0.14), in: .rect(cornerRadius: DesignTokens.Radius.control))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    Text(inventoryCategory.name).font(.headline).foregroundStyle(Color.sacdiaTextPrimary)
                    Spacer()
                    StatusBadge(isActive: inventoryCategory.isActive)
                }
                Text("Icono \(inventoryCategory.icon)")
                    .font(.subheadline)
                    .foregroundStyle(Color.sacdiaTextSecondary)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(inventoryCategory.name), icono \(inventoryCategory.icon), \(inventoryCategory.isActive ? "activo" : "inactivo")")
    }
}
