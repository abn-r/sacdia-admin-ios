import SwiftUI

struct CountryRowView: View {
    let country: Country

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.medium) {
            Image(systemName: "globe.americas.fill")
                .font(.headline)
                .foregroundStyle(Color.sacdiaTextPrimary)
                .frame(width: 42, height: 42)
                .background(Color.sacdiaGreen.opacity(0.24), in: .rect(cornerRadius: DesignTokens.Radius.control))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                Text(country.name)
                    .font(.headline)
                    .foregroundStyle(Color.sacdiaTextPrimary)
                Text(country.abbreviation)
                    .font(.footnote)
                    .foregroundStyle(Color.sacdiaTextSecondary)
            }

            Spacer(minLength: DesignTokens.Spacing.small)
            StatusBadge(isActive: country.isActive)
        }
        .padding(.vertical, DesignTokens.Spacing.xSmall)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(country.name), \(country.abbreviation), \(country.isActive ? "activo" : "inactivo")")
    }
}
