import SwiftUI
import SwiftData

struct SubtractionScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void

    @State private var viewModel = SubtractionViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Subtraction", gameId: "subtraction",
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
            Image(systemName: "minus.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(Color.kidPlayerError)
            Text("Subtraction").font(.largeTitle.weight(.bold))
            Text("Answer 10 subtraction problems").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                diffButton("Easy", sub: "Numbers 1-5", diff: .easy, col: Color.kidPlayerTertiary)
                diffButton("Medium", sub: "Numbers 1-10", diff: .medium, col: Color.kidPlayerSecondary)
                diffButton("Hard", sub: "Numbers 1-20", diff: .hard, col: Color.kidPlayerError)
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
        }
        .buttonStyle(.borderedProminent).tint(col)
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
                VStack(spacing: 32) {
                    HStack(spacing: 16) {
                        numBubble(problem.a)
                        Text("−").font(.system(size: 48, weight: .bold)).foregroundStyle(Color.kidPlayerError)
                        numBubble(problem.b)
                        Text("=").font(.system(size: 48, weight: .bold)).foregroundStyle(.secondary)
                        Text("?").font(.system(size: 56, weight: .bold)).foregroundStyle(Color.kidPlayerPrimary)
                            .frame(width: 90, height: 90)
                            .background(Color.kidPlayerPrimary.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(problem.options, id: \.self) { opt in
                            answerBtn(opt, problem: problem)
                        }
                    }.frame(maxWidth: 400).padding(.horizontal, 24)
                }.id(viewModel.currentRound)
            }

            Spacer()
            Text("\(viewModel.correctCount) correct").font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary).padding(.bottom, KPDimensions.paddingXXL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func numBubble(_ n: Int) -> some View {
        Text("\(n)").font(.system(size: 56, weight: .bold))
            .frame(width: 90, height: 90).background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
    }

    private func answerBtn(_ option: Int, problem: MathProblem) -> some View {
        let sel = viewModel.selectedAnswer == option
        let isCorr = option == problem.correctAnswer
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
