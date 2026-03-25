import SwiftUI
import SwiftData

struct BallSortScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = BallSortViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Ball Sort", gameId: "ballsort", gameState: viewModel.gameState, onBack: onBack,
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
            Text("🧪").font(.system(size: 80))
            Text("Ball Sort").font(.largeTitle.weight(.bold))
            Text("Sort balls by color into tubes").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                dBtn("Easy", "3 colors, 4 tubes", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "4 colors, 5 tubes", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "5 colors, 6 tubes", .hard, Color.kidPlayerError)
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
        VStack(spacing: KPDimensions.spacingL) {
            Text("\(viewModel.moves) moves").font(.headline)
                .padding(.top, KPDimensions.paddingL)

            Spacer()

            // Tubes
            HStack(spacing: 16) {
                ForEach(0..<viewModel.tubes.count, id: \.self) { index in
                    tubeView(index: index)
                }
            }
            .padding(.horizontal, 24)

            Spacer()

            Text("Tap a tube to pick up the top ball, then tap another tube to place it")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .padding(.horizontal, 24).padding(.bottom, KPDimensions.paddingL)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func tubeView(index: Int) -> some View {
        let tube = viewModel.tubes[index]
        let isSelected = viewModel.selectedTube == index
        let cap = viewModel.tubeCapacity

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                viewModel.tapTube(index)
            }
        } label: {
            VStack(spacing: 0) {
                // Balls (bottom to top)
                ForEach((0..<cap).reversed(), id: \.self) { slot in
                    if slot < tube.count {
                        Circle()
                            .fill(tube[slot])
                            .frame(width: 40, height: 40)
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                            .shadow(color: tube[slot].opacity(0.4), radius: 3, y: 1)
                    } else {
                        Circle()
                            .fill(Color.clear)
                            .frame(width: 40, height: 40)
                    }
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .frame(width: 56)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.kidPlayerPrimary : Color.gray.opacity(0.2), lineWidth: isSelected ? 3 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(isSelected ? 1.08 : 1.0)
        .offset(y: isSelected ? -8 : 0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
    }
}
