import SwiftUI
import SwiftData

struct ColorMixScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = ColorMixViewModel()

    var body: some View {
        GameScaffold(
            gameName: "Color Mix", gameId: "colormix", gameState: viewModel.gameState, onBack: onBack,
            onPause: { viewModel.pause() }, onResume: { viewModel.resume() },
            onRestart: { viewModel.startNewGame() }
        ) {
            if viewModel.gameState == .ready {
                VStack(spacing: 24) {
                    Spacer()
                    Text("🎨").font(.system(size: 80))
                    Text("Color Mix").font(.largeTitle.weight(.bold))
                    Text("What color do you get when you mix two colors?").font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    Button { viewModel.startNewGame() } label: {
                        Text("Start").font(.title3.weight(.bold))
                            .frame(width: 200, height: KPDimensions.touchTargetRecommended)
                    }.buttonStyle(.borderedProminent).tint(Color.kidPlayerPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
                    Spacer()
                }.frame(maxWidth: .infinity)
            } else { gameContent }
        }
        .onChange(of: viewModel.gameState) { _, s in
            if case .completed(_, _, let stars, _, _) = s { RewardManager(modelContext: modelContext).addStars(stars) }
        }
    }

    private var gameContent: some View {
        VStack(spacing: 0) {
            Text("Round \(viewModel.currentRound) of \(viewModel.totalRounds)")
                .font(.headline).foregroundStyle(.secondary).padding(.top, KPDimensions.paddingL)

            Spacer()

            if let problem = viewModel.currentProblem {
                VStack(spacing: 32) {
                    Text("What color do you get?").font(.title2.weight(.bold))

                    // Color mixing visualization
                    HStack(spacing: 20) {
                        colorCircle(problem.color1.0, problem.color1.1)
                        Text("+").font(.system(size: 36, weight: .bold)).foregroundStyle(.secondary)
                        colorCircle(problem.color2.0, problem.color2.1)
                        Text("=").font(.system(size: 36, weight: .bold)).foregroundStyle(.secondary)
                        Text("?").font(.system(size: 40, weight: .bold)).foregroundStyle(Color.kidPlayerPrimary)
                            .frame(width: 80, height: 80)
                            .background(Color.kidPlayerPrimary.opacity(0.1))
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.kidPlayerPrimary, style: StrokeStyle(lineWidth: 2, dash: [6])))
                    }

                    // Options
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(problem.options, id: \.1) { color, name in
                            optionBtn(color: color, name: name, correct: problem.resultColor.1)
                        }
                    }.frame(maxWidth: 450).padding(.horizontal, 24)
                }.id(viewModel.currentRound)
            }

            Spacer()
            Text("\(viewModel.correctCount) correct").font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary).padding(.bottom, KPDimensions.paddingXXL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func colorCircle(_ color: Color, _ name: String) -> some View {
        VStack(spacing: 6) {
            Circle().fill(color)
                .frame(width: 80, height: 80)
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(color: color.opacity(0.5), radius: 6)
            Text(name).font(.caption.weight(.medium))
        }
    }

    private func optionBtn(color: Color, name: String, correct: String) -> some View {
        let sel = viewModel.selectedAnswer == name
        let isCorr = name == correct
        let show = viewModel.selectedAnswer != nil
        let borderColor: Color = show && isCorr ? Color.kidPlayerTertiary : (show && sel && !isCorr ? Color.kidPlayerError : Color.gray.opacity(0.2))
        let borderWidth: CGFloat = show && (isCorr || sel) ? 4 : 1

        return Button { viewModel.selectAnswer(name) } label: {
            HStack(spacing: 12) {
                Circle().fill(color).frame(width: 36, height: 36)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                Text(name).font(.headline.weight(.bold))
                Spacer()
                if show && isCorr { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.kidPlayerTertiary) }
                else if show && sel && !isCorr { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.kidPlayerError) }
            }
            .padding(.horizontal, 16)
            .frame(height: KPDimensions.touchTargetRecommended)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(borderColor, lineWidth: borderWidth))
            .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
        }.buttonStyle(.plain).disabled(viewModel.selectedAnswer != nil)
    }
}
