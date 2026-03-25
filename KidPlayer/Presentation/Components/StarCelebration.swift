import SwiftUI

/// Animated star celebration overlay for game completion.
/// Shows stars filling in sequentially with bounce, plus confetti particles.
struct StarCelebration: View {
    let stars: Int  // 1-3
    var onComplete: () -> Void = {}

    @State private var starScales: [CGFloat] = [0, 0, 0]
    @State private var confettiVisible = false
    @State private var confettiPieces: [ConfettiPiece] = []

    var body: some View {
        ZStack {
            // Confetti
            ForEach(confettiPieces) { piece in
                Text(piece.emoji)
                    .font(.system(size: piece.size))
                    .position(x: piece.x, y: confettiVisible ? piece.endY : piece.startY)
                    .opacity(confettiVisible ? 0 : 1)
                    .rotationEffect(.degrees(confettiVisible ? piece.rotation : 0))
            }

            // Stars
            HStack(spacing: 16) {
                ForEach(0..<3, id: \.self) { index in
                    Image(systemName: index < stars ? "star.fill" : "star")
                        .font(.system(size: 60))
                        .foregroundStyle(index < stars ? Color.kidPlayerAccent : Color.gray.opacity(0.3))
                        .scaleEffect(starScales[index])
                        .shadow(color: index < stars ? Color.kidPlayerAccent.opacity(0.5) : .clear, radius: 10)
                }
            }
        }
        .onAppear {
            // Generate confetti
            confettiPieces = (0..<20).map { _ in
                ConfettiPiece(
                    emoji: ["🎉", "✨", "⭐", "🌟", "💫", "🎊"].randomElement()!,
                    x: CGFloat.random(in: 50...350),
                    startY: CGFloat.random(in: -50...0),
                    endY: CGFloat.random(in: 400...600),
                    rotation: Double.random(in: -360...360),
                    size: CGFloat.random(in: 16...28)
                )
            }

            // Animate stars sequentially
            for i in 0..<3 {
                let delay = Double(i) * 0.3
                withAnimation(.spring(response: 0.4, dampingFraction: 0.5).delay(delay)) {
                    starScales[i] = i < stars ? 1.0 : 0.8
                }
            }

            // Confetti after stars
            withAnimation(.easeOut(duration: 2.0).delay(0.9)) {
                confettiVisible = true
            }

            // Completion callback
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                onComplete()
            }
        }
    }
}

private struct ConfettiPiece: Identifiable {
    let id = UUID()
    let emoji: String
    let x: CGFloat
    let startY: CGFloat
    let endY: CGFloat
    let rotation: Double
    let size: CGFloat
}
