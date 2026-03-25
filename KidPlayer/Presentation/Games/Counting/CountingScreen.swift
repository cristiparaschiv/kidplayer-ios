import SwiftUI
import SwiftData

struct CountingScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void

    @State private var viewModel = CountingViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Counting", gameId: "counting",
            gameState: viewModel.gameState,
            onBack: onBack,
            onPause: { viewModel.pause() },
            onResume: { viewModel.resume() },
            onRestart: { showDifficultyPicker = true; viewModel.gameState = .ready }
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

    private var difficultyPicker: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("🔢").font(.system(size: 80))
            Text("Counting").font(.largeTitle.weight(.bold))
            Text("Count the objects!").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                diffButton("Easy", sub: "Count 1-5", diff: .easy, col: Color.kidPlayerTertiary)
                diffButton("Medium", sub: "Count 1-10", diff: .medium, col: Color.kidPlayerSecondary)
                diffButton("Hard", sub: "Count 1-15", diff: .hard, col: Color.kidPlayerError)
            }.frame(maxWidth: 300)
            Spacer()
        }.frame(maxWidth: .infinity)
    }

    private func diffButton(_ title: String, sub: String, diff: Difficulty, col: Color) -> some View {
        Button {
            viewModel.startNewGame(difficulty: diff)
            showDifficultyPicker = false
        } label: {
            VStack(spacing: 2) {
                Text(title).font(.headline.weight(.bold))
                Text(sub).font(.caption).opacity(0.8)
            }.frame(maxWidth: .infinity).frame(height: KPDimensions.touchTargetRecommended)
        }.buttonStyle(.borderedProminent).tint(col)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
    }

    private var gameContent: some View {
        VStack(spacing: 0) {
            Text("Round \(viewModel.currentRound) of \(viewModel.totalRounds)")
                .font(.headline).foregroundStyle(.secondary).padding(.top, KPDimensions.paddingL)
            ProgressView(value: Double(viewModel.currentRound), total: Double(viewModel.totalRounds))
                .tint(Color.kidPlayerPrimary).padding(.horizontal, 40).padding(.top, 8)

            Spacer()

            if let problem = viewModel.currentProblem {
                VStack(spacing: 24) {
                    // Question
                    Text("How many \(problem.label) do you see?")
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.center)

                    // Objects display
                    objectsGrid(emoji: problem.emoji, count: problem.count)
                        .frame(maxWidth: 500)
                        .padding(.horizontal, 24)

                    // Answer options
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(problem.options, id: \.self) { opt in
                            answerBtn(opt, correct: problem.count)
                        }
                    }.frame(maxWidth: 400).padding(.horizontal, 24)
                }.id(viewModel.currentRound)
            }

            Spacer()
            Text("\(viewModel.correctCount) correct").font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary).padding(.bottom, KPDimensions.paddingXXL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func objectsGrid(emoji: String, count: Int) -> some View {
        let cols = min(count, 5)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: max(cols, 1))

        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(0..<count, id: \.self) { _ in
                Text(emoji)
                    .font(.system(size: 40))
                    .frame(width: 56, height: 56)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
            }
        }
        .padding(16)
        .background(Color.kidPlayerPrimary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func answerBtn(_ option: Int, correct: Int) -> some View {
        let sel = viewModel.selectedAnswer == option
        let isCorr = option == correct
        let show = viewModel.selectedAnswer != nil
        let bg: Color = show && isCorr ? Color.kidPlayerTertiary : (show && sel && !isCorr ? Color.kidPlayerError : Color.kidPlayerPrimary)

        return Button { viewModel.selectAnswer(option) } label: {
            HStack {
                Text("\(option)").font(.system(size: 32, weight: .bold))
                if show && isCorr { Image(systemName: "checkmark.circle.fill").font(.title2) }
                else if show && sel && !isCorr { Image(systemName: "xmark.circle.fill").font(.title2) }
            }.frame(maxWidth: .infinity).frame(height: KPDimensions.touchTargetLarge)
                .foregroundStyle(.white).background(bg)
                .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
                .shadow(color: bg.opacity(0.3), radius: 6, y: 3)
        }.disabled(viewModel.selectedAnswer != nil)
            .scaleEffect(sel ? 0.95 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: sel)
    }
}
