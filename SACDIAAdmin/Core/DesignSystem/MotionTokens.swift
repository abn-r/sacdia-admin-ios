import SwiftUI

enum MotionTokens {
    /// Use only for state changes that benefit from feedback; callers must honor `accessibilityReduceMotion`.
    static let stateChange = Animation.easeInOut(duration: 0.18)
}
