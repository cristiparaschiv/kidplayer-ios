import SwiftUI
import SwiftData

/// Memory Match game screen
struct MemoryGameScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void

    @State private var viewModel = MemoryGameViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Memory Match", gameId: "memory",
            gameState: viewModel.gameState,
            onBack: onBack,
            onPause: { viewModel.pause() },
            onResume: { viewModel.resume() },
            onRestart: {
                showDifficultyPicker = true
                viewModel.gameState = .ready
            },
            starsEarned: {
                if case .completed(_, _, let stars, _, _) = viewModel.gameState { return stars }
                return 0
            }()
        ) {
            if showDifficultyPicker {
                difficultySelection
            } else {
                gameBoard
            }
        }
        .onChange(of: viewModel.gameState) { _, newState in
            if case .completed(_, _, let stars, _, _) = newState {
                let manager = RewardManager(modelContext: modelContext)
                manager.addStars(stars)
            }
        }
    }

    // MARK: - Difficulty Selection

    private var difficultySelection: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("Choose Difficulty")
                .font(.title.weight(.bold))

            VStack(spacing: 16) {
                difficultyButton("Easy", subtitle: "3 pairs (6 cards)", difficulty: .easy, color: Color.kidPlayerTertiary)
                difficultyButton("Medium", subtitle: "6 pairs (12 cards)", difficulty: .medium, color: Color.kidPlayerSecondary)
                difficultyButton("Hard", subtitle: "8 pairs (16 cards)", difficulty: .hard, color: Color.kidPlayerError)
            }
            .frame(maxWidth: 300)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func difficultyButton(_ title: String, subtitle: String, difficulty: Difficulty, color: Color) -> some View {
        Button {
            viewModel.startNewGame(difficulty: difficulty)
            showDifficultyPicker = false
        } label: {
            VStack(spacing: 4) {
                Text(title)
                    .font(.title3.weight(.bold))
                Text(subtitle)
                    .font(.caption)
                    .opacity(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: KPDimensions.touchTargetLarge)
        }
        .buttonStyle(.borderedProminent)
        .tint(color)
        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        VStack(spacing: KPDimensions.spacingM) {
            // Status bar
            HStack {
                Label("\(viewModel.matchedPairs)/\(viewModel.totalPairs) pairs", systemImage: "checkmark.circle")
                    .font(.headline)
                Spacer()
                Label("\(viewModel.moves) moves", systemImage: "hand.tap")
                    .font(.headline)
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.top, KPDimensions.paddingS)

            // Card grid
            GeometryReader { geo in
                let columns = viewModel.gridColumns
                let spacing: CGFloat = 12
                let totalSpacing = spacing * CGFloat(columns - 1) + KPDimensions.paddingL * 2
                let cardWidth = (geo.size.width - totalSpacing) / CGFloat(columns)
                let cardHeight = min(cardWidth * 1.3, (geo.size.height - 40) / CGFloat((viewModel.cards.count + columns - 1) / columns) - spacing)

                let gridColumns = Array(repeating: GridItem(.fixed(cardWidth), spacing: spacing), count: columns)

                ScrollView {
                    LazyVGrid(columns: gridColumns, spacing: spacing) {
                        ForEach(Array(viewModel.cards.enumerated()), id: \.element.id) { index, card in
                            MemoryCardView(
                                card: card,
                                cardHeight: cardHeight,
                                onTap: { viewModel.onCardTap(index) }
                            )
                        }
                    }
                    .padding(.horizontal, KPDimensions.paddingL)
                }
            }
        }
    }
}

// MARK: - Memory Card View

struct MemoryCardView: View {
    let card: MemoryCard
    let cardHeight: CGFloat
    let onTap: () -> Void

    @State private var flipDegrees: Double = 0

    var body: some View {
        Button(action: onTap) {
            ZStack {
                if card.isFaceUp || card.isMatched {
                    // Face up - show symbol
                    RoundedRectangle(cornerRadius: 12)
                        .fill(card.isMatched ? card.symbol.color.opacity(0.3) : .white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(card.isMatched ? card.symbol.color : Color.gray.opacity(0.3), lineWidth: card.isMatched ? 3 : 1)
                        )
                        .overlay(
                            Text(card.symbol.emoji)
                                .font(.system(size: min(cardHeight * 0.5, 50)))
                        )
                } else {
                    // Face down - show card back
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [Color.kidPlayerPrimary, Color.kidPlayerPrimary.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            Image(systemName: "questionmark")
                                .font(.system(size: min(cardHeight * 0.3, 30), weight: .bold))
                                .foregroundStyle(.white.opacity(0.6))
                        )
                }
            }
            .frame(height: cardHeight)
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .rotation3DEffect(
            .degrees(card.isFaceUp || card.isMatched ? 0 : 0),
            axis: (x: 0, y: 1, z: 0)
        )
        .animation(.easeInOut(duration: 0.3), value: card.isFaceUp)
        .animation(.easeInOut(duration: 0.3), value: card.isMatched)
        .opacity(card.isMatched ? 0.7 : 1.0)
        .scaleEffect(card.isMatched ? 0.95 : 1.0)
        .disabled(card.isFaceUp || card.isMatched)
        .accessibilityLabel(card.isFaceUp || card.isMatched ? card.symbol.rawValue : "Hidden card")
    }
}
