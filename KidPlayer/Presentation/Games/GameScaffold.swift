import SwiftUI

/// Common wrapper for all games. Provides header, pause/completion dialogs, and star celebration.
struct GameScaffold<Content: View>: View {
    let gameName: String
    var gameId: String = ""
    let gameState: GameState
    let onBack: () -> Void
    let onPause: () -> Void
    let onResume: () -> Void
    let onRestart: () -> Void
    var totalStars: Int = 0
    var starsEarned: Int = 0
    @ViewBuilder let content: () -> Content

    @State private var hasPlayedCompletion = false

    var body: some View {
        ZStack {
            // Background
            Color.kidPlayerBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                gameHeader
                    .zIndex(1)

                // Game content
                content()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Pause overlay
            if case .paused = gameState {
                pauseDialog
            }

            // Completion overlay
            if case .completed(let won, let score, let stars, let moves, let time) = gameState {
                completionDialog(won: won, score: score, stars: stars, moves: moves, timeMs: time)
            }
        }
        .statusBarHidden(false)
        .task(id: gameId) {
            if !gameId.isEmpty {
                try? await Task.sleep(for: .milliseconds(300))
                SoundManager.shared.playGameIntro(gameId: gameId)
            }
        }
        .onChange(of: gameState) { _, newState in
            if case .completed = newState, !hasPlayedCompletion {
                hasPlayedCompletion = true
                SoundManager.shared.playCompletion()
                HapticFeedback.success()
            } else if !newState.isCompleted {
                hasPlayedCompletion = false
            }
        }
    }

    // MARK: - Header

    private var gameHeader: some View {
        HStack {
            // Back button
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(.black.opacity(0.3))
                    .clipShape(Circle())
            }
            .accessibilityLabel("Back to games")

            Spacer()

            // Game name
            Text(gameName)
                .font(.title3.weight(.bold))
                .foregroundStyle(.primary)

            Spacer()

            // Score display
            if gameState.score > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Color.kidPlayerAccent)
                    Text("\(gameState.score)")
                        .font(.headline.weight(.bold))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
            }

            // Pause button
            if gameState.isPlaying {
                Button(action: onPause) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(.black.opacity(0.3))
                        .clipShape(Circle())
                }
                .accessibilityLabel("Pause game")
            }

            // Restart button
            Button(action: onRestart) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(.black.opacity(0.3))
                    .clipShape(Circle())
            }
            .accessibilityLabel("Restart game")
        }
        .padding(.horizontal, KPDimensions.paddingL)
        .padding(.vertical, KPDimensions.paddingS)
        .background(Color.kidPlayerPrimaryContainer.opacity(0.9))
    }

    // MARK: - Pause Dialog

    private var pauseDialog: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "pause.circle.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(Color.kidPlayerPrimary)

                Text("Game Paused")
                    .font(.title.weight(.bold))

                VStack(spacing: 12) {
                    dialogButton("Resume", icon: "play.fill", color: Color.kidPlayerTertiary, action: onResume)
                    dialogButton("Restart", icon: "arrow.counterclockwise", color: Color.kidPlayerSecondary, action: onRestart)
                    dialogButton("Exit", icon: "xmark", color: Color.kidPlayerError, action: onBack)
                }
            }
            .padding(32)
            .frame(maxWidth: 320)
            .background(Color.kidPlayerSurface)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.dialogCornerRadius))
            .shadow(radius: 20)
        }
    }

    // MARK: - Completion Dialog

    private func completionDialog(won: Bool, score: Int, stars: Int, moves: Int, timeMs: Int64) -> some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()

            // Star celebration behind the dialog
            if won && stars > 0 {
                StarCelebration(stars: stars)
            }

            VStack(spacing: 20) {
                // Title
                Text(won ? "Great Job!" : "Nice Try!")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(won ? Color.kidPlayerTertiary : Color.kidPlayerSecondary)

                // Stars
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { index in
                        Image(systemName: index < stars ? "star.fill" : "star")
                            .font(.system(size: 40))
                            .foregroundStyle(index < stars ? Color.kidPlayerAccent : Color.gray.opacity(0.3))
                            .scaleEffect(index < stars ? 1.0 : 0.8)
                    }
                }

                // Score
                Text("Score: \(score)")
                    .font(.title2.weight(.semibold))

                // Stats
                if moves > 0 {
                    Text("Moves: \(moves)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if timeMs > 0 {
                    let seconds = timeMs / 1000
                    Text("Time: \(seconds / 60):\(String(format: "%02d", seconds % 60))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                // Buttons
                VStack(spacing: 12) {
                    dialogButton("Play Again", icon: "arrow.counterclockwise", color: Color.kidPlayerPrimary, action: onRestart)
                    dialogButton("Back to Games", icon: "square.grid.2x2", color: Color.kidPlayerSecondary, action: onBack)
                }
                .padding(.top, 8)
            }
            .padding(32)
            .frame(maxWidth: 360)
            .background(Color.kidPlayerSurface)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.dialogCornerRadius))
            .shadow(radius: 20)
        }
    }

    // MARK: - Dialog Button

    private func dialogButton(_ title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .frame(height: KPDimensions.touchTargetRecommended)
        }
        .buttonStyle(.borderedProminent)
        .tint(color)
        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
    }
}
