import SwiftUI

/// Shimmer loading effect for placeholder content. Respects Reduce Motion.
struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content.opacity(0.7)
        } else {
            content
                .overlay(
                    LinearGradient(
                        colors: [.clear, .white.opacity(0.4), .clear],
                        startPoint: .init(x: phase - 0.5, y: 0.5),
                        endPoint: .init(x: phase + 0.5, y: 0.5)
                    )
                    .blendMode(.screen)
                )
                .onAppear {
                    withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                        phase = 2
                    }
                }
        }
    }
}

extension View {
    func shimmer() -> some View {
        modifier(ShimmerModifier())
    }
}

/// Grid of shimmer placeholder cards matching the video grid layout
struct VideoGridShimmer: View {
    var columns: Int = 3
    var itemCount: Int = 9

    var body: some View {
        let gridColumns = Array(repeating: GridItem(.flexible(), spacing: KPDimensions.gridSpacingTablet), count: columns)

        LazyVGrid(columns: gridColumns, spacing: KPDimensions.gridSpacingTablet) {
            ForEach(0..<itemCount, id: \.self) { _ in
                RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadius)
                    .fill(Color.gray.opacity(0.15))
                    .aspectRatio(16.0/9.0, contentMode: .fit)
                    .shimmer()
            }
        }
        .padding(KPDimensions.gridSpacingTablet)
    }
}
