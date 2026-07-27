import SwiftUI

enum MotionTokens {
    /// Use only for state changes that benefit from feedback; callers must honor `accessibilityReduceMotion`.
    static let stateChange = Animation.smooth(duration: 0.22)
    static let press = Animation.smooth(duration: 0.12)
}
