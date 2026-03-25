import SwiftUI
import SwiftData

struct LetterMatchScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void

    @State private var viewModel = LetterMatchViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Letter Match", gameId: "lettermatch",
            gameState: viewModel.gameState,
            onBack: onBack,
            onPause: { viewModel.pause() },
            onResume: { viewModel.resume() },
            onRestart: { showDifficultyPicker = true; viewModel.gameState = .ready }
        ) {
            if showDifficultyPicker { difficultyPicker }
            else { gameBoard }
        }
        .onChange(of: viewModel.gameState) { _, newState in
            if case .completed(_, _, let stars, _, _) = newState {
                RewardManager(modelContext: modelContext).addStars(stars)
            }
        }
    }

    private var difficultyPicker: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Aa").font(.system(size: 80, weight: .bold)).foregroundStyle(Color.kidPlayerPrimary)
            Text("Letter Match").font(.largeTitle.weight(.bold))
            Text("Match uppercase to lowercase").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                diffBtn("Easy", sub: "4 pairs (8 cards)", diff: .easy, col: Color.kidPlayerTertiary)
                diffBtn("Medium", sub: "6 pairs (12 cards)", diff: .medium, col: Color.kidPlayerSecondary)
                diffBtn("Hard", sub: "8 pairs (16 cards)", diff: .hard, col: Color.kidPlayerError)
            }.frame(maxWidth: 300)
            Spacer()
        }.frame(maxWidth: .infinity)
    }

    private func diffBtn(_ t: String, sub: String, diff: Difficulty, col: Color) -> some View {
        Button {
            viewModel.startNewGame(difficulty: diff); showDifficultyPicker = false
        } label: {
            VStack(spacing: 2) { Text(t).font(.headline.weight(.bold)); Text(sub).font(.caption).opacity(0.8) }
                .frame(maxWidth: .infinity).frame(height: KPDimensions.touchTargetRecommended)
        }.buttonStyle(.borderedProminent).tint(col).clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
    }

    private var gameBoard: some View {
        VStack(spacing: KPDimensions.spacingM) {
            HStack {
                Label("\(viewModel.matchedPairs)/\(viewModel.totalPairs) pairs", systemImage: "checkmark.circle")
                    .font(.headline)
                Spacer()
                Label("\(viewModel.moves) moves", systemImage: "hand.tap").font(.headline)
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.top, KPDimensions.paddingS)

            GeometryReader { geo in
                let columns = viewModel.gridColumns
                let spacing: CGFloat = 12
                let totalSpacing = spacing * CGFloat(columns - 1) + KPDimensions.paddingL * 2
                let cardWidth = (geo.size.width - totalSpacing) / CGFloat(columns)
                let cardHeight = min(cardWidth * 1.3, (geo.size.height - 40) / CGFloat((viewModel.cards.count + columns - 1) / columns) - spacing)
                let gridCols = Array(repeating: GridItem(.fixed(cardWidth), spacing: spacing), count: columns)

                ScrollView {
                    LazyVGrid(columns: gridCols, spacing: spacing) {
                        ForEach(Array(viewModel.cards.enumerated()), id: \.element.id) { index, card in
                            letterCardView(card: card, height: cardHeight) {
                                viewModel.onCardTap(index)
                            }
                        }
                    }
                    .padding(.horizontal, KPDimensions.paddingL)
                }
            }
        }
    }

    private func letterCardView(card: LetterCard, height: CGFloat, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) {
            ZStack {
                if card.isFaceUp || card.isMatched {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(card.isMatched ? Color.kidPlayerTertiary.opacity(0.2) : .white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(card.isMatched ? Color.kidPlayerTertiary : Color.gray.opacity(0.3), lineWidth: card.isMatched ? 3 : 1)
                        )
                        .overlay(
                            Text(card.letter)
                                .font(.system(size: min(height * 0.5, 44), weight: .bold))
                                .foregroundStyle(card.letter == card.letter.uppercased() ? Color.kidPlayerPrimary : Color.kidPlayerSecondary)
                        )
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(LinearGradient(colors: [Color.kidPlayerSecondary, Color.kidPlayerSecondary.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(
                            Text("?").font(.system(size: min(height * 0.3, 30), weight: .bold)).foregroundStyle(.white.opacity(0.6))
                        )
                }
            }
            .frame(height: height)
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.3), value: card.isFaceUp)
        .animation(.easeInOut(duration: 0.3), value: card.isMatched)
        .opacity(card.isMatched ? 0.7 : 1.0)
        .disabled(card.isFaceUp || card.isMatched)
    }
}
