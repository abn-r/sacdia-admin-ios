import SwiftUI

struct DashboardView: View {
    var body: some View {
        ContentUnavailableView(
            "Resumen operativo",
            systemImage: "rectangle.3.group",
            description: Text("Los indicadores operativos aparecerán aquí cuando sus contratos estén disponibles.")
        )
        .navigationTitle("Resumen")
    }
}
