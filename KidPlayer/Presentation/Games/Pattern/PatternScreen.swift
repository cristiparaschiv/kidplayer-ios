import SwiftUI
import SwiftData

struct PatternScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = PatternViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Pattern", gameId: "pattern", gameState: viewModel.gameState, onBack: onBack,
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
            Image(systemName: "square.grid.3x3").font(.system(size: 80)).foregroundStyle(Color.kidPlayerPrimary)
            Text("Pattern").font(.largeTitle.weight(.bold))
            Text("Complete the pattern!").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                dBtn("Easy", "2-element patterns", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "3-element patterns", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "4-element patterns", .hard, Color.kidPlayerError)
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
                    Text("What comes next?").font(.title2.weight(.bold))

                    // Pattern sequence
                    HStack(spacing: 12) {
                        ForEach(0..<problem.sequence.count, id: \.self) { i in
                            if i < problem.visibleCount {
                                Image(systemName: problem.sequence[i].symbol)
                                    .font(.system(size: 40))
                                    .foregroundStyle(problem.sequence[i].color)
                                    .frame(width: 60, height: 60)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .shadow(color: .black.opacity(0.1), radius: 3, y: 1)
                            } else {
                                Text("?").font(.system(size: 40, weight: .bold))
                                    .foregroundStyle(Color.kidPlayerPrimary)
                                    .frame(width: 60, height: 60)
                                    .background(Color.kidPlayerPrimary.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.kidPlayerPrimary, style: StrokeStyle(lineWidth: 2, dash: [6])))
                            }
                        }
                    }

                    // Options
                    HStack(spacing: 16) {
                        ForEach(problem.options, id: \.self) { opt in
                            optionBtn(opt, correct: problem.correctAnswer)
                        }
                    }
                }.id(viewModel.currentRound)
            }

            Spacer()
            Text("\(viewModel.correctCount) correct").font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary).padding(.bottom, KPDimensions.paddingXXL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func optionBtn(_ opt: PatternElement, correct: PatternElement) -> some View {
        let sel = viewModel.selectedAnswer == opt
        let isCorr = opt == correct
        let show = viewModel.selectedAnswer != nil
        let borderColor: Color = show && isCorr ? Color.kidPlayerTertiary : (show && sel && !isCorr ? Color.kidPlayerError : Color.gray.opacity(0.3))
        let borderWidth: CGFloat = show && (isCorr || sel) ? 4 : 1

        return Button { viewModel.selectAnswer(opt) } label: {
            Image(systemName: opt.symbol).font(.system(size: 36)).foregroundStyle(opt.color)
                .frame(width: 80, height: 80)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(borderColor, lineWidth: borderWidth))
                .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        }.disabled(viewModel.selectedAnswer != nil)
            .scaleEffect(sel ? 0.9 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: sel)
    }
}
