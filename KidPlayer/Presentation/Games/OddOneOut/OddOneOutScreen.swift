import SwiftUI
import SwiftData

struct OddOneOutScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = OddOneOutViewModel()

    var body: some View {
        GameScaffold(
            gameName: "Odd One Out", gameId: "oddoneout", gameState: viewModel.gameState, onBack: onBack,
            onPause: { viewModel.pause() }, onResume: { viewModel.resume() },
            onRestart: { viewModel.startNewGame() }
        ) {
            if viewModel.gameState == .ready {
                VStack(spacing: 24) {
                    Spacer()
                    Text("🔍").font(.system(size: 80))
                    Text("Odd One Out").font(.largeTitle.weight(.bold))
                    Text("Find the one that doesn't belong!").font(.title3).foregroundStyle(.secondary)
                    Button { viewModel.startNewGame() } label: {
                        Text("Start").font(.title3.weight(.bold))
                            .frame(width: 200, height: KPDimensions.touchTargetRecommended)
                    }.buttonStyle(.borderedProminent).tint(Color.kidPlayerPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))
                    Spacer()
                }.frame(maxWidth: .infinity)
            } else {
                gameContent
            }
        }
        .onChange(of: viewModel.gameState) { _, s in
            if case .completed(_, _, let stars, _, _) = s { RewardManager(modelContext: modelContext).addStars(stars) }
        }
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
                    Text(problem.hint).font(.title2.weight(.bold))

                    // 2x2 grid of items
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 24) {
                        ForEach(Array(problem.items.enumerated()), id: \.offset) { index, item in
                            itemButton(index: index, emoji: item.0, isOdd: item.1)
                        }
                    }
                    .frame(maxWidth: 400)
                    .padding(.horizontal, 24)
                }.id(viewModel.currentRound)
            }

            Spacer()
            Text("\(viewModel.correctCount) correct").font(.headline)
                .foregroundStyle(Color.kidPlayerTertiary).padding(.bottom, KPDimensions.paddingXXL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func itemButton(index: Int, emoji: String, isOdd: Bool) -> some View {
        let sel = viewModel.selectedIndex == index
        let show = viewModel.selectedIndex != nil
        let borderColor: Color
        if show && isOdd { borderColor = Color.kidPlayerTertiary }
        else if show && sel && !isOdd { borderColor = Color.kidPlayerError }
        else { borderColor = Color.gray.opacity(0.2) }
        let borderWidth: CGFloat = show && (isOdd || sel) ? 4 : 1

        return Button { viewModel.selectItem(index) } label: {
            VStack {
                Text(emoji).font(.system(size: 64))
                if show && isOdd {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.kidPlayerTertiary)
                } else if show && sel && !isOdd {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Color.kidPlayerError)
                }
            }
            .frame(width: 140, height: 140)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(borderColor, lineWidth: borderWidth))
            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.selectedIndex != nil)
        .scaleEffect(sel ? 0.95 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: sel)
    }
}
