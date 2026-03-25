import SwiftUI
import SwiftData

struct AdditionScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void

    @State private var viewModel = AdditionViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Addition", gameId: "addition",
            gameState: viewModel.gameState,
            onBack: onBack,
            onPause: { viewModel.pause() },
            onResume: { viewModel.resume() },
            onRestart: {
                showDifficultyPicker = true
                viewModel.gameState = .ready
            }
        ) {
            if showDifficultyPicker {
                difficultyPicker
            } else {
                gameContent
            }
        }
        .onChange(of: viewModel.gameState) { _, newState in
            if case .completed(_, _, let stars, _, _) = newState {
                RewardManager(modelContext: modelContext).addStars(stars)
            }
        }
    }

    // MARK: - Difficulty Picker

    private var difficultyPicker: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "plus.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(Color.kidPlayerSecondary)

            Text("Addition")
                .font(.largeTitle.weight(.bold))

            Text("Answer 10 addition problems")
                .font(.title3)
                .foregroundStyle(.secondary)

            VStack(spacing: 12) {
                difficultyButton("Easy", subtitle: "Numbers 1-5", difficulty: .easy, color: Color.kidPlayerTertiary)
                difficultyButton("Medium", subtitle: "Numbers 1-10", difficulty: .medium, color: Color.kidPlayerSecondary)
                difficultyButton("Hard", subtitle: "Numbers 1-20", difficulty: .hard, color: Color.kidPlayerError)
            }
            .frame(maxWidth: 300)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func difficultyButton(_ title: String, subtitle: String, difficulty: Difficulty, color: Color) -> some View {
        Button {
            viewModel.startNewGame(difficulty: difficulty)
            showDifficultyPicker = false
        } label: {
            VStack(spacing: 2) {
                Text(title).font(.headline.weight(.bold))
                Text(subtitle).font(.caption).opacity(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: KPDimensions.touchTargetRecommended)
        }
        .buttonStyle(.borderedProminent)
        .tint(color)
        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
    }

    // MARK: - Game Content

    private var gameContent: some View {
        VStack(spacing: 0) {
            // Round indicator
            Text("Round \(viewModel.currentRound) of \(viewModel.totalRounds)")
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.top, KPDimensions.paddingL)

            // Progress bar
            ProgressView(value: Double(viewModel.currentRound), total: Double(viewModel.totalRounds))
                .tint(Color.kidPlayerPrimary)
                .padding(.horizontal, 40)
                .padding(.top, 8)

            Spacer()

            // Problem display
            if let problem = viewModel.currentProblem {
                problemView(problem: problem)
                    .id(viewModel.currentRound) // Force re-render each round
            }

            Spacer()

            // Score
            Text("\(viewModel.correctCount) correct")
                .font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary)
                .padding(.bottom, KPDimensions.paddingXXL)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Problem View

    @ViewBuilder
    private func problemView(problem: MathProblem) -> some View {
        VStack(spacing: 32) {
            // Equation
            HStack(spacing: 16) {
                numberBubble(problem.a)
                Text("+")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(Color.kidPlayerSecondary)
                numberBubble(problem.b)
                Text("=")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(.secondary)
                Text("?")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(Color.kidPlayerPrimary)
                    .frame(width: 90, height: 90)
                    .background(Color.kidPlayerPrimary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }

            // Answer options (2x2 grid)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                ForEach(problem.options, id: \.self) { option in
                    answerButton(option, problem: problem)
                }
            }
            .frame(maxWidth: 400)
            .padding(.horizontal, 24)
        }
    }

    private func numberBubble(_ number: Int) -> some View {
        Text("\(number)")
            .font(.system(size: 56, weight: .bold))
            .frame(width: 90, height: 90)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
    }

    private func answerButton(_ option: Int, problem: MathProblem) -> some View {
        let isSelected = viewModel.selectedAnswer == option
        let isCorrectAnswer = option == problem.correctAnswer
        let showResult = viewModel.selectedAnswer != nil

        let bgColor: Color
        if showResult && isCorrectAnswer {
            bgColor = Color.kidPlayerTertiary
        } else if showResult && isSelected && !isCorrectAnswer {
            bgColor = Color.kidPlayerError
        } else {
            bgColor = Color.kidPlayerPrimary
        }

        return Button {
            viewModel.selectAnswer(option)
        } label: {
            HStack {
                Text("\(option)")
                    .font(.system(size: 32, weight: .bold))

                if showResult && isCorrectAnswer {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                } else if showResult && isSelected && !isCorrectAnswer {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: KPDimensions.touchTargetLarge)
            .foregroundStyle(.white)
            .background(bgColor)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
            .shadow(color: bgColor.opacity(0.3), radius: 6, y: 3)
        }
        .disabled(viewModel.selectedAnswer != nil)
        .scaleEffect(isSelected ? 0.95 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
    }
}
