import SwiftUI

struct FieldErrorView: View {
    let issue: FormIssue?

    var body: some View {
        if let issue {
            Label(issue.message, systemImage: "exclamationmark.circle")
                .font(.footnote)
                .foregroundStyle(Color.sacdiaError)
                .accessibilityLabel(Text("Error: \(issue.message)"))
                .accessibilityIdentifier("field-error-\(issue.field ?? "global")")
        }
    }
}

struct OfflineBanner: View {
    var body: some View {
        Label("Sin conexión. Las modificaciones requieren conexión a internet.", systemImage: "wifi.slash")
            .font(.footnote)
            .foregroundStyle(Color.sacdiaTextPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DesignTokens.Spacing.medium)
            .background(Color.sacdiaYellow.opacity(0.2), in: .rect(cornerRadius: DesignTokens.Radius.control))
            .overlay {
                RoundedRectangle(cornerRadius: DesignTokens.Radius.control)
                    .stroke(Color.sacdiaYellow.opacity(0.55))
            }
            .accessibilityAddTraits(.isStaticText)
    }
}

struct StatusBadge: View {
    let isActive: Bool

    var body: some View {
        Label(isActive ? "Activo" : "Inactivo", systemImage: isActive ? "checkmark.circle.fill" : "pause.circle.fill")
            .font(.caption.bold())
            .foregroundStyle(Color.sacdiaTextPrimary)
            .padding(.horizontal, DesignTokens.Spacing.small)
            .padding(.vertical, DesignTokens.Spacing.xSmall)
            .background(
                isActive ? Color.sacdiaGreen.opacity(0.22) : Color.sacdiaSurfaceMuted,
                in: .capsule
            )
            .overlay {
                Capsule()
                    .stroke(isActive ? Color.sacdiaGreen.opacity(0.45) : Color.sacdiaBorder)
            }
            .accessibilityLabel(Text(isActive ? "Estado: activo" : "Estado: inactivo"))
    }
}

struct ReviewActionBar: View {
    let primaryTitle: LocalizedStringKey
    let isPrimaryEnabled: Bool
    let primaryAction: () -> Void

    var body: some View {
        Button(primaryTitle, action: primaryAction)
            .buttonStyle(SacdiaPrimaryButtonStyle())
            .disabled(!isPrimaryEnabled)
            .frame(minHeight: DesignTokens.controlMinimumHeight)
    }
}

struct OperationLoadingView: View {
    let title: LocalizedStringKey
    var body: some View {
        ContentUnavailableView {
            VStack(spacing: DesignTokens.compactSpacing) {
                ProgressView()
                    .tint(Color.sacdiaCoral)
                Text(title)
            }
        }
    }
}

struct OperationEmptyView: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let actionTitle: LocalizedStringKey?
    let action: (() -> Void)?
    var body: some View {
        VStack(spacing: DesignTokens.sectionSpacing) {
            ContentUnavailableView(title, systemImage: "tray", description: Text(message))
            if let actionTitle, let action { Button(actionTitle, action: action).frame(minHeight: DesignTokens.controlMinimumHeight) }
        }
    }
}

struct OperationErrorView: View {
    let title: LocalizedStringKey
    let error: APIError
    let retry: (() -> Void)?
    var body: some View {
        VStack(spacing: DesignTokens.sectionSpacing) {
            ContentUnavailableView(title, systemImage: "exclamationmark.triangle", description: Text(error.message))
            if let retry { Button("Reintentar", action: retry).frame(minHeight: DesignTokens.controlMinimumHeight) }
        }
    }
}

struct OperationOfflineView: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var body: some View { ContentUnavailableView(title, systemImage: "wifi.slash", description: Text(message)) }
}

struct OperationInlineErrorView: View {
    let error: APIError
    let retry: (() -> Void)?
    let message: String?
    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.compactSpacing) {
            Label(message ?? error.message, systemImage: "exclamationmark.triangle")
                .foregroundStyle(Color.sacdiaError).accessibilityLabel(Text("Error: \(message ?? error.message)"))
            if let retry { Button("Reintentar", action: retry).frame(minHeight: DesignTokens.controlMinimumHeight) }
        }
    }
}

#Preview("Estados operativos") {
    VStack(alignment: .leading, spacing: DesignTokens.sectionSpacing) {
        OfflineBanner()
        StatusBadge(isActive: true)
        FieldErrorView(issue: FormIssue(field: "name", message: "El nombre es obligatorio."))
        ReviewActionBar(primaryTitle: "Aprobar", isPrimaryEnabled: true) {}
        OperationLoadingView(title: "Cargando")
        OperationEmptyView(title: "Sin resultados", message: "No hay elementos para mostrar.", actionTitle: "Reintentar", action: {})
        OperationErrorView(title: "No fue posible cargar", error: APIError.invalidResponse(message: "Error de ejemplo"), retry: {})
    }
    .padding()
}
