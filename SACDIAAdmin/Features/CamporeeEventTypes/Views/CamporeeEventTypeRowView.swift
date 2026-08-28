import SwiftUI

struct CamporeeEventTypeRowView: View {
    let camporeeEventType: CamporeeEventType

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.medium) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.headline)
                .foregroundStyle(camporeeEventType.isActive ? Color.sacdiaYellow : Color.sacdiaCoral)
                .frame(width: 42, height: 42)
                .background(
                    (camporeeEventType.isActive ? Color.sacdiaYellow : Color.sacdiaCoral).opacity(0.14),
                    in: .rect(cornerRadius: DesignTokens.Radius.control)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                        Text(camporeeEventType.name)
                            .font(.headline)
                            .foregroundStyle(Color.sacdiaTextPrimary)
                        Text(camporeeEventType.code)
                            .font(.caption.monospaced())
                            .foregroundStyle(Color.sacdiaTextSecondary)
                        if let displayOrder = camporeeEventType.displayOrder {
                            Text("Orden \(displayOrder)")
                                .font(.caption)
                                .foregroundStyle(Color.sacdiaTextSecondary)
                        }
                    }
                    Spacer()
                    StatusBadge(isActive: camporeeEventType.isActive)
                }
                if let description = camporeeEventType.description, !description.isEmpty {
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
            "\(camporeeEventType.name), código \(camporeeEventType.code), orden \(camporeeEventType.displayOrder.map(String.init) ?? "sin ordenar"), \(camporeeEventType.isActive ? "activo" : "inactivo")"
        )
    }
}
