import SwiftUI

struct DashboardCapabilityCard: View {
    let route: AppRoute
    let description: LocalizedStringKey
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SacdiaSurface {
                HStack(spacing: DesignTokens.Spacing.large) {
                    Image(systemName: route.symbolName)
                        .font(.title2)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                        .frame(width: 48, height: 48)
                        .background(accent.opacity(0.26), in: .rect(cornerRadius: DesignTokens.Radius.control))

                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                        Text(route.title)
                            .font(.headline)
                            .foregroundStyle(Color.sacdiaTextPrimary)
                        Text(description)
                            .font(.subheadline)
                            .foregroundStyle(Color.sacdiaTextSecondary)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.right")
                        .font(.footnote.bold())
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre el módulo \(route.title).")
    }
}
