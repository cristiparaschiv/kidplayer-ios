import SwiftUI
import SwiftData

struct CompareScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = CompareViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Compare", gameId: "compare", gameState: viewModel.gameState, onBack: onBack,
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
            Text("⚖️").font(.system(size: 80))
            Text("Compare").font(.largeTitle.weight(.bold))
            Text("Which is more? Which is less?").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                dBtn("Easy", "Numbers 1-10", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "Numbers 1-20", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "Numbers 1-50", .hard, Color.kidPlayerError)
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
                    Text(problem.question.text)
                        .font(.system(size: 32, weight: .bold))

                    HStack(spacing: 40) {
                        sideButton(value: problem.leftValue, emoji: problem.leftEmoji, side: 0, problem: problem)
                        Text("or").font(.title2).foregroundStyle(.secondary)
                        sideButton(value: problem.rightValue, emoji: problem.rightEmoji, side: 1, problem: problem)
                    }
                }.id(viewModel.currentRound)
            }

            Spacer()
            Text("\(viewModel.correctCount) correct").font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary).padding(.bottom, KPDimensions.paddingXXL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func sideButton(value: Int, emoji: String, side: Int, problem: CompareProblem) -> some View {
        let sel = viewModel.selectedSide == side
        let isCorr = side == problem.correctSide
        let show = viewModel.selectedSide != nil
        let borderColor: Color = show && isCorr ? Color.kidPlayerTertiary : (show && sel && !isCorr ? Color.kidPlayerError : Color.gray.opacity(0.2))
        let borderWidth: CGFloat = show && (isCorr || sel) ? 4 : 1

        return Button { viewModel.selectSide(side) } label: {
            VStack(spacing: 12) {
                Text("\(value)")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(.primary)

                // Show emoji objects (up to 10, then just the number)
                if value <= 10 {
                    let rows = value <= 5 ? 1 : 2
                    let perRow = value <= 5 ? value : (value + 1) / 2
                    VStack(spacing: 4) {
                        ForEach(0..<rows, id: \.self) { row in
                            HStack(spacing: 4) {
                                let start = row * perRow
                                let end = min(start + perRow, value)
                                ForEach(start..<end, id: \.self) { _ in
                                    Text(emoji).font(.system(size: 20))
                                }
                            }
                        }
                    }
                }

                if show {
                    Image(systemName: isCorr ? "checkmark.circle.fill" : (sel ? "xmark.circle.fill" : ""))
                        .foregroundStyle(isCorr ? Color.kidPlayerTertiary : Color.kidPlayerError)
                        .font(.title2)
                }
            }
            .frame(width: 160, height: 200)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(borderColor, lineWidth: borderWidth))
            .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.selectedSide != nil)
        .scaleEffect(sel ? 0.95 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: sel)
    }
}
