import SwiftUI

/// Adds a subtle cartoon background image behind content, matching the Android app's
/// ExtraSubtleBackgroundWrapper / KidFriendlyBackgroundWrapper.
struct CartoonBackground<Content: View>: View {
    var opacity: Double = 0.12
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            Color.kidPlayerBackground.ignoresSafeArea()

            Image("cartoon_background")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .opacity(opacity)
                .ignoresSafeArea()

            content()
        }
    }
}

extension View {
    /// Wraps this view with a subtle cartoon background.
    func withCartoonBackground(opacity: Double = 0.12) -> some View {
        CartoonBackground(opacity: opacity) { self }
    }
}
