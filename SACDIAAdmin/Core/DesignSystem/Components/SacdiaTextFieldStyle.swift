import SwiftUI

struct SacdiaTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(.horizontal, DesignTokens.Spacing.medium)
            .frame(minHeight: DesignTokens.primaryControlHeight)
            .background(Color.sacdiaSurfaceMuted, in: .rect(cornerRadius: DesignTokens.Radius.control))
            .overlay {
                RoundedRectangle(cornerRadius: DesignTokens.Radius.control)
                    .stroke(Color.sacdiaBorder)
            }
    }
}
