import SwiftUI

enum DesignTokens {
    enum Spacing {
        static let xSmall: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let xLarge: CGFloat = 24
        static let xxLarge: CGFloat = 32
    }

    enum Radius {
        static let control: CGFloat = 12
        static let card: CGFloat = 18
        static let hero: CGFloat = 24
    }

    static let controlMinimumHeight: CGFloat = 44
    static let primaryControlHeight: CGFloat = 50
    static let screenMargin: CGFloat = Spacing.large
    static let contentMaxWidth: CGFloat = 720

    static let compactSpacing: CGFloat = Spacing.small
    static let sectionSpacing: CGFloat = Spacing.large
}

extension Color {
    static let sacdiaCoral = Color("BrandCoral")
    static let sacdiaGreen = Color("BrandGreen")
    static let sacdiaYellow = Color("BrandYellow")
    static let sacdiaNavy = Color("BrandNavy")
    static let sacdiaCanvas = Color("Canvas")
    static let sacdiaSurface = Color("Surface")
    static let sacdiaSurfaceMuted = Color("SurfaceMuted")
    static let sacdiaBorder = Color("Border")
    static let sacdiaTextPrimary = Color("TextPrimary")
    static let sacdiaTextSecondary = Color("TextSecondary")
    static let sacdiaError = Color("SemanticError")
    static let sacdiaActionBackground = Color("ActionBackground")
    static let sacdiaActionForeground = Color("ActionForeground")
}
