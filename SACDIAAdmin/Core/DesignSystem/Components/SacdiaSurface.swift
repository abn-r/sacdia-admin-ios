import SwiftUI

struct SacdiaSurface<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(DesignTokens.Spacing.large)
            .background(Color.sacdiaSurface, in: .rect(cornerRadius: DesignTokens.Radius.card))
            .overlay {
                RoundedRectangle(cornerRadius: DesignTokens.Radius.card)
                    .stroke(Color.sacdiaBorder)
            }
            .shadow(color: .black.opacity(0.05), radius: 16, y: 6)
    }
}
