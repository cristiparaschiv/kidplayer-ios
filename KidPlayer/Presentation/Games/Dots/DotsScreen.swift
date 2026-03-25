import SwiftUI
import SwiftData

struct DotsScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = DotsViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Connect Dots", gameId: "dots", gameState: viewModel.gameState, onBack: onBack,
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
            Text("✏️").font(.system(size: 80))
            Text("Connect the Dots").font(.largeTitle.weight(.bold))
            Text("Tap the dots in order: 1, 2, 3...").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                dBtn("Easy", "8 dots", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "12 dots", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "16 dots", .hard, Color.kidPlayerError)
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
        VStack(spacing: KPDimensions.spacingM) {
            HStack {
                Text("Round \(viewModel.currentRound)/\(viewModel.totalRounds)").font(.headline)
                Spacer()
                Text("Next: \(viewModel.nextDotIndex < viewModel.dots.count ? viewModel.dots[viewModel.nextDotIndex].id : 0)")
                    .font(.headline).foregroundStyle(Color.kidPlayerPrimary)
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.top, KPDimensions.paddingS)

            GeometryReader { geo in
                let size = min(geo.size.width - 32, geo.size.height - 16)

                ZStack {
                    // Background
                    RoundedRectangle(cornerRadius: 16).fill(Color.white)
                        .shadow(color: .black.opacity(0.1), radius: 6, y: 3)

                    // Lines
                    Canvas { context, canvasSize in
                        for (from, to) in viewModel.connectedLines {
                            var path = Path()
                            path.move(to: CGPoint(x: from.x * size, y: from.y * size))
                            path.addLine(to: CGPoint(x: to.x * size, y: to.y * size))
                            context.stroke(path, with: .color(Color.kidPlayerPrimary), lineWidth: 3)
                        }
                    }

                    // Dots
                    ForEach(viewModel.dots) { dot in
                        let x = dot.position.x * size
                        let y = dot.position.y * size
                        let isNext = viewModel.nextDotIndex < viewModel.dots.count && viewModel.dots[viewModel.nextDotIndex].id == dot.id

                        Button { viewModel.tapDot(dot.id) } label: {
                            ZStack {
                                Circle()
                                    .fill(dot.isConnected ? Color.kidPlayerTertiary : (isNext ? Color.kidPlayerPrimary : Color.gray.opacity(0.4)))
                                    .frame(width: isNext ? 48 : 36, height: isNext ? 48 : 36)

                                Text("\(dot.id)")
                                    .font(.system(size: isNext ? 18 : 14, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        }
                        .position(x: x, y: y)
                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: dot.isConnected)
                    }
                }
                .frame(width: size, height: size)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
                .offset(x: viewModel.wrongTap ? -8 : 0)
                .animation(.default.repeatCount(3, autoreverses: true).speed(6), value: viewModel.wrongTap)
            }
        }
    }
}
