import SwiftUI

struct DashboardHeroView: View {
    let isOnline: Bool
    let availableModuleCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xLarge) {
            HStack(alignment: .top) {
                Image(decorative: "LogoSACDIA")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 58, height: 58)

                Spacer()

                Label(isOnline ? "En línea" : "Sin conexión", systemImage: isOnline ? "wifi" : "wifi.slash")
                    .font(.footnote.bold())
                    .foregroundStyle(Color.sacdiaNavy)
                    .padding(.horizontal, DesignTokens.Spacing.medium)
                    .padding(.vertical, DesignTokens.Spacing.small)
                    .background(isOnline ? Color.sacdiaGreen : Color.sacdiaYellow, in: .capsule)
            }

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.small) {
                Text("Operaciones claras, decisiones seguras")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)
                Text("\(availableModuleCount) módulos disponibles para tu perfil administrativo.")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.82))
            }
        }
        .padding(DesignTokens.Spacing.xLarge)
        .background(Color.sacdiaNavy, in: .rect(cornerRadius: DesignTokens.Radius.hero))
        .overlay(alignment: .bottomTrailing) {
            HStack(spacing: DesignTokens.Spacing.small) {
                Circle().fill(Color.sacdiaCoral).frame(width: 12, height: 12)
                Circle().fill(Color.sacdiaGreen).frame(width: 12, height: 12)
                Circle().fill(Color.sacdiaYellow).frame(width: 12, height: 12)
            }
            .padding(DesignTokens.Spacing.large)
            .accessibilityHidden(true)
        }
        .shadow(color: .sacdiaNavy.opacity(0.22), radius: 20, y: 8)
    }
}
