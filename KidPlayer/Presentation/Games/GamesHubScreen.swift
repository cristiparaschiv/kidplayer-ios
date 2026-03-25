import SwiftUI
import SwiftData

/// Games selection hub with 3-column grid of game cards.
struct GamesHubScreen: View {
    @Environment(DependencyContainer.self) private var deps
    @Environment(\.modelContext) private var modelContext

    @State private var viewModel: GamesHubViewModel?
    @State private var selectedGameId: String?

    var body: some View {
        let vm = viewModel ?? GamesHubViewModel(
            rewardManager: RewardManager(modelContext: modelContext)
        )

        NavigationStack {
            ZStack {
                Color.kidPlayerBackground.ignoresSafeArea()

                ScrollView {
                    // Star total banner
                    if vm.totalStars > 0 {
                        HStack(spacing: 8) {
                            Image(systemName: "star.fill")
                                .font(.title3)
                                .foregroundStyle(Color.kidPlayerAccent)
                            Text("\(vm.totalStars) Stars Earned!")
                                .font(.headline.weight(.bold))
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.kidPlayerAccent.opacity(0.15))
                        .clipShape(Capsule())
                        .padding(.top, KPDimensions.paddingL)
                    }

                    // Game grid - responsive columns
                    GeometryReader { geo in
                    let colCount = geo.size.width > 900 ? 4 : 3
                    let columns = Array(repeating: GridItem(.flexible(), spacing: 24), count: colCount)

                    LazyVGrid(columns: columns, spacing: 24) {
                        ForEach(vm.games) { game in
                            GameCard(gameInfo: game) {
                                if game.isAvailable {
                                    selectedGameId = game.id
                                }
                            }
                            .frame(minHeight: 180)
                        }
                    }
                    .padding(28)
                    } // GeometryReader
                }
            }
            .navigationTitle("Games")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if vm.totalStars > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .foregroundStyle(Color.kidPlayerAccent)
                            Text("\(vm.totalStars)")
                                .font(.headline.weight(.bold))
                        }
                    }
                }
            }
            .toolbarBackground(Color.kidPlayerPrimaryContainer, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarTitleMenu {} // Removes the "..." menu
        }
        .onAppear {
            if viewModel == nil {
                let newVM = GamesHubViewModel(
                    rewardManager: RewardManager(modelContext: modelContext)
                )
                viewModel = newVM
                newVM.load()
            } else {
                viewModel?.load()
            }

            // Play "pick a game" sound every time games tab appears
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                SoundManager.shared.playPickAGame()
            }
        }
        .fullScreenCover(item: $selectedGameId) { gameId in
            gameScreen(for: gameId)
        }
    }

    @ViewBuilder
    private func gameScreen(for gameId: String) -> some View {
        switch gameId {
        case "memory":
            MemoryGameScreen(onBack: { selectedGameId = nil })
        case "tictactoe":
            TicTacToeScreen(onBack: { selectedGameId = nil })
        case "addition":
            AdditionScreen(onBack: { selectedGameId = nil })
        case "subtraction":
            SubtractionScreen(onBack: { selectedGameId = nil })
        case "counting":
            CountingScreen(onBack: { selectedGameId = nil })
        case "shapes":
            ShapesScreen(onBack: { selectedGameId = nil })
        case "spelling":
            SpellingScreen(onBack: { selectedGameId = nil })
        case "lettermatch":
            LetterMatchScreen(onBack: { selectedGameId = nil })
        case "hangman":
            HangmanScreen(onBack: { selectedGameId = nil })
        case "pattern":
            PatternScreen(onBack: { selectedGameId = nil })
        case "maze":
            MazeScreen(onBack: { selectedGameId = nil })
        case "coloring":
            ColoringScreen(onBack: { selectedGameId = nil })
        case "sliding":
            SlidingPuzzleScreen(onBack: { selectedGameId = nil })
        case "shapepuzzle":
            ShapePuzzleScreen(onBack: { selectedGameId = nil })
        case "gridpuzzle":
            GridPuzzleScreen(onBack: { selectedGameId = nil })
        case "match3":
            Match3Screen(onBack: { selectedGameId = nil })
        case "ballsort":
            BallSortScreen(onBack: { selectedGameId = nil })
        case "oddoneout":
            OddOneOutScreen(onBack: { selectedGameId = nil })
        case "dots":
            DotsScreen(onBack: { selectedGameId = nil })
        case "compare":
            CompareScreen(onBack: { selectedGameId = nil })
        case "numberbonds":
            NumberBondsScreen(onBack: { selectedGameId = nil })
        case "colormix":
            ColorMixScreen(onBack: { selectedGameId = nil })
        case "wordsearch":
            WordSearchScreen(onBack: { selectedGameId = nil })
        case "crossword":
            CrosswordScreen(onBack: { selectedGameId = nil })
        case "sudoku":
            SudokuScreen(onBack: { selectedGameId = nil })
        case "analogclock":
            AnalogClockScreen(onBack: { selectedGameId = nil })
        case "spotdiff":
            SpotDiffScreen(onBack: { selectedGameId = nil })
        default:
            VStack(spacing: 20) {
                Text("Game: \(gameId)")
                    .font(.title)
                Text("Coming soon!")
                    .foregroundStyle(.secondary)
                Button("Back") { selectedGameId = nil }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}
