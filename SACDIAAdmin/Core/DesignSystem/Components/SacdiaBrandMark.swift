import SwiftUI

struct SacdiaBrandMark: View {
    var compact = false

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.medium) {
            Image(decorative: "LogoSACDIA")
                .resizable()
                .scaledToFit()
                .frame(width: compact ? 48 : 72, height: compact ? 48 : 72)
                .shadow(color: .sacdiaNavy.opacity(0.12), radius: 10, y: 4)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                Text("SACDIA")
                    .font(compact ? .title2.bold() : .largeTitle.bold())
                    .foregroundStyle(Color.sacdiaTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Administración")
                    .font(compact ? .subheadline : .headline)
                    .foregroundStyle(Color.sacdiaTextSecondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("SACDIA Administración")
    }
}
