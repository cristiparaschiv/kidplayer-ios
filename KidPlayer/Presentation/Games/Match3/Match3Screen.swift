import SwiftUI
import SwiftData

struct Match3Screen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = Match3ViewModel()

    var body: some View {
        GameScaffold(
            gameName: "Match 3", gameId: "match3", gameState: viewModel.gameState, onBack: onBack,
            onPause: { viewModel.pause() }, onResume: { viewModel.resume() },
            onRestart: { viewModel.startNewGame() }
        ) {
            if viewModel.gameState == .ready {
                VStack(spacing: 24) {
                    Spacer()
                    Text("🟡🔵🔴").font(.system(size: 60))
                    Text("Match 3").font(.largeTitle.weight(.bold))
                    Text("Swap gems to make 3 or more in a row").font(.title3).foregroundStyle(.secondary)
                    Text("20 moves to score as high as you can!").font(.body).foregroundStyle(.secondary)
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
        VStack(spacing: KPDimensions.spacingM) {
            HStack {
                Text("Score: \(viewModel.score)").font(.headline)
                Spacer()
                Text("Moves: \(viewModel.movesLeft)").font(.headline)
                    .foregroundStyle(viewModel.movesLeft <= 3 ? Color.kidPlayerError : .primary)
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.top, KPDimensions.paddingS)

            GeometryReader { geo in
                let size = min(geo.size.width - 32, geo.size.height - 16)
                let cellSize = size / CGFloat(viewModel.cols)

                VStack(spacing: 0) {
                    ForEach(0..<viewModel.rows, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<viewModel.cols, id: \.self) { col in
                                gemView(row: row, col: col, size: cellSize)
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
    }

    private func gemView(row: Int, col: Int, size: CGFloat) -> some View {
        let gem = viewModel.grid[row][col]
        let isSelected = viewModel.selectedGem?.0 == row && viewModel.selectedGem?.1 == col

        return Button {
            viewModel.tapGem(row: row, col: col)
        } label: {
            Text(gem.type.emoji)
                .font(.system(size: size * 0.6))
                .frame(width: size, height: size)
                .background(isSelected ? Color.kidPlayerPrimary.opacity(0.2) : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(isSelected ? Color.kidPlayerPrimary : Color.gray.opacity(0.15), lineWidth: isSelected ? 3 : 0.5)
                )
        }
        .buttonStyle(.plain)
        .scaleEffect(isSelected ? 1.15 : 1.0)
        .animation(.spring(response: 0.2, dampingFraction: 0.6), value: isSelected)
    }
}
