import SwiftUI

/// Reusable animation specs matching the Android app's bouncy, kid-friendly feel.
/// Respects Reduce Motion accessibility setting.
enum KPAnimations {
    /// Bouncy spring for playful interactions (cards, buttons)
    static var bouncy: Animation {
        if UIAccessibility.isReduceMotionEnabled {
            return .easeInOut(duration: 0.2)
        }
        return .spring(response: 0.4, dampingFraction: 0.6)
    }

    /// Gentle spring for smooth transitions
    static var gentle: Animation {
        if UIAccessibility.isReduceMotionEnabled {
            return .easeInOut(duration: 0.2)
        }
        return .spring(response: 0.5, dampingFraction: 0.8)
    }

    /// Snappy spring for quick feedback
    static var snappy: Animation {
        if UIAccessibility.isReduceMotionEnabled {
            return .easeInOut(duration: 0.15)
        }
        return .spring(response: 0.3, dampingFraction: 0.7)
    }

    /// Slow spring for dramatic effects
    static var slow: Animation {
        if UIAccessibility.isReduceMotionEnabled {
            return .easeInOut(duration: 0.3)
        }
        return .spring(response: 0.8, dampingFraction: 0.7)
    }

    /// Standard fade duration
    static let fadeDuration: Double = 0.2

    /// Controls auto-hide delay in seconds
    static let controlsAutoHide: Double = 5.0

    /// Splash breathing animation duration
    static let breathingDuration: Double = 1.5
}

// MARK: - Bouncy Tap Modifier

struct BouncyTapModifier: ViewModifier {
    @State private var isPressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let action: () -> Void

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed && !reduceMotion ? 0.92 : 1.0)
            .animation(KPAnimations.bouncy, value: isPressed)
            .onLongPressGesture(minimumDuration: 0, pressing: { pressing in
                isPressed = pressing
            }, perform: action)
    }
}

extension View {
    /// Adds a bouncy tap effect matching the Android app's bouncyClickable modifier.
    func bouncyTap(action: @escaping () -> Void) -> some View {
        modifier(BouncyTapModifier(action: action))
    }
}

// MARK: - Breathing Animation

struct BreathingModifier: ViewModifier {
    @State private var scale: CGFloat = 1.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(
                    .easeInOut(duration: KPAnimations.breathingDuration)
                    .repeatForever(autoreverses: true)
                ) {
                    scale = 1.15
                }
            }
    }
}

extension View {
    /// Adds a breathing scale animation (1.0 -> 1.15). Disabled when Reduce Motion is on.
    func breathing() -> some View {
        modifier(BreathingModifier())
    }
}
