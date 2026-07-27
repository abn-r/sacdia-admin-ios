import SwiftUI

struct SacdiaPrimaryButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.sacdiaActionForeground)
            .frame(maxWidth: .infinity, minHeight: DesignTokens.primaryControlHeight)
            .padding(.horizontal, DesignTokens.Spacing.large)
            .background(Color.sacdiaActionBackground, in: .rect(cornerRadius: DesignTokens.Radius.control))
            .opacity(isEnabled ? (configuration.isPressed ? 0.86 : 1) : 0.42)
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.98 : 1))
            .animation(reduceMotion ? nil : MotionTokens.press, value: configuration.isPressed)
    }
}
