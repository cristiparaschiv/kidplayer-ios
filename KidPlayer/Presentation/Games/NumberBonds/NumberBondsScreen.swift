import SwiftUI
import SwiftData

struct NumberBondsScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = NumberBondsViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Number Bonds", gameId: "numberbonds", gameState: viewModel.gameState, onBack: onBack,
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
            Text("🔗").font(.system(size: 80))
            Text("Number Bonds").font(.largeTitle.weight(.bold))
            Text("Find the missing number!").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                dBtn("Easy", "Bonds to 5", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "Bonds to 10", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "Bonds to 20", .hard, Color.kidPlayerError)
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
        VStack(spacing: 0) {
            Text("Round \(viewModel.currentRound) of \(viewModel.totalRounds)")
                .font(.headline).foregroundStyle(.secondary).padding(.top, KPDimensions.paddingL)
            ProgressView(value: Double(viewModel.currentRound), total: Double(viewModel.totalRounds))
                .tint(Color.kidPlayerPrimary).padding(.horizontal, 40).padding(.top, 8)

            Spacer()

            if let problem = viewModel.currentProblem {
                VStack(spacing: 32) {
                    // Bond diagram
                    bondDiagram(problem: problem)

                    // Answer options
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(problem.options, id: \.self) { opt in
                            answerBtn(opt, correct: problem.correctAnswer)
                        }
                    }.frame(maxWidth: 400).padding(.horizontal, 24)
                }.id(viewModel.currentRound)
            }

            Spacer()
            Text("\(viewModel.correctCount) correct").font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary).padding(.bottom, KPDimensions.paddingXXL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Bond Diagram (triangle: total at top, two parts at bottom)

    private func bondDiagram(problem: BondProblem) -> some View {
        VStack(spacing: 8) {
            // Total (top)
            bondBubble(
                value: problem.missingPart == 2 ? "?" : "\(problem.total)",
                isMissing: problem.missingPart == 2,
                color: Color.kidPlayerSecondary
            )

            // Lines
            HStack(spacing: 80) {
                Rectangle().fill(Color.gray.opacity(0.4)).frame(width: 2, height: 30).rotationEffect(.degrees(-30))
                Rectangle().fill(Color.gray.opacity(0.4)).frame(width: 2, height: 30).rotationEffect(.degrees(30))
            }

            // Parts (bottom)
            HStack(spacing: 60) {
                bondBubble(
                    value: problem.missingPart == 0 ? "?" : "\(problem.partA)",
                    isMissing: problem.missingPart == 0,
                    color: Color.kidPlayerPrimary
                )
                bondBubble(
                    value: problem.missingPart == 1 ? "?" : "\(problem.partB)",
                    isMissing: problem.missingPart == 1,
                    color: Color.kidPlayerTertiary
                )
            }
        }
    }

    private func bondBubble(value: String, isMissing: Bool, color: Color) -> some View {
        Text(value)
            .font(.system(size: 40, weight: .bold))
            .foregroundStyle(isMissing ? color : .white)
            .frame(width: 80, height: 80)
            .background(isMissing ? color.opacity(0.15) : color)
            .clipShape(Circle())
            .overlay(
                Circle().stroke(color, lineWidth: isMissing ? 3 : 0)
            )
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
