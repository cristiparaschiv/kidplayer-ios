import SwiftUI
import SwiftData

struct WordSearchScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = WordSearchViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Word Search", gameId: "wordsearch", gameState: viewModel.gameState, onBack: onBack,
            onPause: { viewModel.pause() }, onResume: { viewModel.resume() },
            onRestart: { showDifficultyPicker = true; viewModel.gameState = .ready }
        ) {
            if showDifficultyPicker { difficultyPicker } else { gameContent }
        }
        .onChange(of: viewModel.gameState) { _, s in
            if case .completed(_, _, let stars, _, _) = s { RewardManager(modelContext: modelContext).addStars(stars) }
        }
    }

    private var difficultyPicker: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("🔠").font(.system(size: 80))
            Text("Word Search").font(.largeTitle.weight(.bold))
            Text("Find the hidden words!").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                dBtn("Easy", "3 words, horizontal/vertical", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "4 words", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "5 words + diagonals", .hard, Color.kidPlayerError)
            }.frame(maxWidth: 300)
            Spacer()
        }.frame(maxWidth: .infinity)
    }

    private func dBtn(_ t: String, _ s: String, _ d: Difficulty, _ c: Color) -> some View {
        Button { viewModel.startNewGame(difficulty: d); showDifficultyPicker = false } label: {
            VStack(spacing: 2) { Text(t).font(.headline.weight(.bold)); Text(s).font(.caption).opacity(0.8) }
                .frame(maxWidth: .infinity).frame(height: KPDimensions.touchTargetRecommended)
        }.buttonStyle(.borderedProminent).tint(c).clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
    }

    private var gameContent: some View {
        HStack(spacing: KPDimensions.spacingL) {
            // Grid
            if let puzzle = viewModel.puzzle {
                GeometryReader { geo in
                    let size = min(geo.size.width, geo.size.height)
                    let cellSize = size / CGFloat(puzzle.size)

                    VStack(spacing: 0) {
                        ForEach(0..<puzzle.size, id: \.self) { row in
                            HStack(spacing: 0) {
                                ForEach(0..<puzzle.size, id: \.self) { col in
                                    let isFirstTap = viewModel.firstTap?.0 == row && viewModel.firstTap?.1 == col

                                    Button { viewModel.tapCell(row, col) } label: {
                                        Text(String(puzzle.grid[row][col]))
                                            .font(.system(size: cellSize * 0.5, weight: .bold, design: .monospaced))
                                            .frame(width: cellSize, height: cellSize)
                                            .background(isFirstTap ? Color.kidPlayerPrimary.opacity(0.3) : Color.clear)
                                            .overlay(
                                                Rectangle().stroke(Color.gray.opacity(0.15), lineWidth: 0.5)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.1), radius: 6, y: 3)
                    .frame(width: size, height: size)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
            }

            // Word list
            if let puzzle = viewModel.puzzle {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Find these words:").font(.headline).padding(.top, KPDimensions.paddingL)

                    ForEach(puzzle.words, id: \.self) { word in
                        let found = puzzle.foundWords.contains(word)
                        HStack(spacing: 8) {
                            Image(systemName: found ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(found ? Color.kidPlayerTertiary : .secondary)
                            Text(word)
                                .font(.title3.weight(.bold))
                                .strikethrough(found)
                                .foregroundStyle(found ? .secondary : .primary)
                        }
                    }

                    Spacer()

                    Text(viewModel.firstTap != nil ? "Now tap the end of the word" : "Tap the first letter")
                        .font(.caption).foregroundStyle(.secondary)

                    Text("\(viewModel.foundCount)/\(puzzle.words.count) found")
                        .font(.headline).foregroundStyle(Color.kidPlayerTertiary)
                        .padding(.bottom, KPDimensions.paddingL)
                }
                .frame(width: 180)
            }
        }
        .padding(.horizontal, KPDimensions.paddingL)
    }
}
