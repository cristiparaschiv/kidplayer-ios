import SwiftUI

/// Kid-friendly dimensions matching the Android app's Dimensions.kt.
/// All touch targets meet WCAG AAA standards for children.
enum KPDimensions {
    // MARK: - Touch Targets (WCAG AAA for children)
    static let touchTargetMin: CGFloat = 48
    static let touchTargetRecommended: CGFloat = 56
    static let touchTargetLarge: CGFloat = 64
    static let touchTargetExtraLarge: CGFloat = 80  // Nav bar

    // MARK: - Icon Sizes
    static let iconSmall: CGFloat = 20
    static let iconMedium: CGFloat = 24
    static let iconLarge: CGFloat = 28
    static let iconExtraLarge: CGFloat = 32
    static let iconHuge: CGFloat = 40

    // MARK: - Spacing
    static let spacingXXS: CGFloat = 2
    static let spacingXS: CGFloat = 4
    static let spacingS: CGFloat = 8
    static let spacingM: CGFloat = 12
    static let spacingL: CGFloat = 16
    static let spacingXL: CGFloat = 20
    static let spacingXXL: CGFloat = 24
    static let spacingXXXL: CGFloat = 32
    static let spacingHuge: CGFloat = 40

    // MARK: - Padding
    static let paddingXS: CGFloat = 4
    static let paddingS: CGFloat = 8
    static let paddingM: CGFloat = 12
    static let paddingL: CGFloat = 16
    static let paddingXL: CGFloat = 20
    static let paddingXXL: CGFloat = 24

    // MARK: - Corner Radius
    static let cardCornerRadius: CGFloat = 20       // Playful, rounded
    static let cardCornerRadiusSmall: CGFloat = 12
    static let buttonCornerRadius: CGFloat = 16
    static let dialogCornerRadius: CGFloat = 24
    static let chipCornerRadius: CGFloat = 12

    // MARK: - Grid
    static let gridSpacingPhone: CGFloat = 16
    static let gridSpacingTablet: CGFloat = 24

    // MARK: - Breakpoints
    static let tabletMinWidth: CGFloat = 600
    static let desktopMinWidth: CGFloat = 840

    /// Number of grid columns based on available width
    static func gridColumns(for width: CGFloat) -> Int {
        width >= tabletMinWidth ? 3 : 2
    }

    /// Grid spacing based on available width
    static func gridSpacing(for width: CGFloat) -> CGFloat {
        width >= tabletMinWidth ? gridSpacingTablet : gridSpacingPhone
    }
}
