import SwiftUI

struct FieldErrorView: View {
    let issue: FormIssue?

    var body: some View {
        if let issue {
            Label(issue.message, systemImage: "exclamationmark.circle")
                .font(.footnote)
                .foregroundStyle(.red)
                .accessibilityLabel(Text("Error: \(issue.message)"))
                .accessibilityIdentifier("field-error-\(issue.field ?? "global")")
        }
    }
}

struct OfflineBanner: View {
    var body: some View {
        Label("Sin conexión. Las modificaciones requieren conexión a internet.", systemImage: "wifi.slash")
            .font(.footnote)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DesignTokens.compactSpacing)
            .background(.quaternary, in: .rect(cornerRadius: 8))
            .accessibilityAddTraits(.isStaticText)
    }
}

struct StatusBadge: View {
    let isActive: Bool

    var body: some View {
        Text(isActive ? "Activo" : "Inactivo")
            .font(.caption.weight(.medium))
            .foregroundStyle(isActive ? .green : .secondary)
            .accessibilityLabel(Text(isActive ? "Estado: activo" : "Estado: inactivo"))
    }
}

struct ReviewActionBar: View {
    let primaryTitle: LocalizedStringKey
    let isPrimaryEnabled: Bool
    let primaryAction: () -> Void

    var body: some View {
        Button(primaryTitle, action: primaryAction)
            .buttonStyle(.borderedProminent)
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
                .foregroundStyle(.red).accessibilityLabel(Text("Error: \(message ?? error.message)"))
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
