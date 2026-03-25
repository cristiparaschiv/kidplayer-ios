import SwiftUI
import SwiftData

struct TicTacToeScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void

    @State private var viewModel = TicTacToeViewModel()

    var body: some View {
        GameScaffold(
            gameName: "Tic Tac Toe", gameId: "tictactoe",
            gameState: viewModel.gameState,
            onBack: onBack,
            onPause: { viewModel.pause() },
            onResume: { viewModel.resume() },
            onRestart: { viewModel.startNewGame() }
        ) {
            if viewModel.gameState == .ready {
                // Start prompt
                VStack(spacing: 24) {
                    Spacer()
                    Image(systemName: "xmark.circle")
                        .font(.system(size: 80))
                        .foregroundStyle(Color.kidPlayerPrimary)

                    Text("Tic Tac Toe")
                        .font(.largeTitle.weight(.bold))

                    Text("You are X, the computer is O")
                        .font(.title3)
                        .foregroundStyle(.secondary)

                    Button {
                        viewModel.startNewGame()
                    } label: {
                        Text("Start Game")
                            .font(.title3.weight(.bold))
                            .frame(width: 200, height: KPDimensions.touchTargetRecommended)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.kidPlayerPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))

                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                gameContent
            }
        }
        .onChange(of: viewModel.gameState) { _, newState in
            if case .completed(_, _, let stars, _, _) = newState {
                let manager = RewardManager(modelContext: modelContext)
                manager.addStars(stars)
            }
        }
    }

    // MARK: - Game Content

    private var gameContent: some View {
        VStack(spacing: KPDimensions.spacingL) {
            // Scoreboard
            HStack(spacing: 32) {
                scoreLabel("You (X)", score: viewModel.playerScore, color: Color.kidPlayerPrimary)
                scoreLabel("Draws", score: viewModel.draws, color: .secondary)
                scoreLabel("AI (O)", score: viewModel.aiScore, color: Color.kidPlayerError)
            }
            .padding(.top, KPDimensions.paddingL)

            // Turn indicator
            if viewModel.gameState.isPlaying {
                Text(viewModel.currentTurn == .x ? "Your turn!" : "Computer is thinking...")
                    .font(.title3.weight(.medium))
                    .foregroundStyle(viewModel.currentTurn == .x ? Color.kidPlayerPrimary : Color.kidPlayerError)
            }

            Spacer()

            // Game board
            boardView
                .frame(maxWidth: 400, maxHeight: 400)
                .aspectRatio(1, contentMode: .fit)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Board

    private var boardView: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let cellSize = (size - 16) / 3  // 8pt spacing between cells

            VStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { col in
                            let index = row * 3 + col
                            cellView(index: index, size: cellSize)
                        }
                    }
                }
            }
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }

    private func cellView(index: Int, size: CGFloat) -> some View {
        let cell = viewModel.board[index]
        let isWinningCell: Bool = {
            if case .win(_, let pattern) = viewModel.result {
                return pattern.contains(index)
            }
            return false
        }()

        return Button {
            viewModel.onCellTap(index)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(isWinningCell ? Color.kidPlayerAccent.opacity(0.3) : Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(isWinningCell ? Color.kidPlayerAccent : Color.gray.opacity(0.2), lineWidth: isWinningCell ? 4 : 1)
                    )

                switch cell {
                case .x:
                    Image(systemName: "xmark")
                        .font(.system(size: size * 0.4, weight: .bold))
                        .foregroundStyle(Color.kidPlayerPrimary)
                case .o:
                    Image(systemName: "circle")
                        .font(.system(size: size * 0.35, weight: .bold))
                        .foregroundStyle(Color.kidPlayerError)
                case .empty:
                    EmptyView()
                }
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .disabled(cell != .empty || viewModel.currentTurn != .x || !viewModel.gameState.isPlaying)
        .scaleEffect(cell != .empty ? 1.0 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: cell)
    }

    // MARK: - Score Label

    private func scoreLabel(_ title: String, score: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(score)")
                .font(.title.weight(.bold))
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
