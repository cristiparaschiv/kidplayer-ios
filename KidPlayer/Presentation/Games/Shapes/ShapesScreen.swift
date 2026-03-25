import SwiftUI
import SwiftData

struct ShapesScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void

    @State private var viewModel = ShapesViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Shapes", gameId: "shapes",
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
            Image(systemName: "triangle.fill")
                .font(.system(size: 80))
                .foregroundStyle(Color.kidPlayerPrimary)
            Text("Shapes").font(.largeTitle.weight(.bold))
            Text("What shape is this?").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                diffButton("Easy", sub: "4 basic shapes", diff: .easy, col: Color.kidPlayerTertiary)
                diffButton("Medium", sub: "6 shapes", diff: .medium, col: Color.kidPlayerSecondary)
                diffButton("Hard", sub: "8 shapes", diff: .hard, col: Color.kidPlayerError)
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
                VStack(spacing: 32) {
                    Text("What shape is this?")
                        .font(.title2.weight(.bold))

                    // Shape drawing
                    shapeView(for: problem.shape)
                        .frame(width: 160, height: 160)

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

    // MARK: - Shape Drawing

    @ViewBuilder
    private func shapeView(for shape: ShapeKind) -> some View {
        let color = Color.kidPlayerPrimary

        switch shape {
        case .circle:
            Circle().fill(color).overlay(Circle().stroke(.white, lineWidth: 4))
        case .square:
            RoundedRectangle(cornerRadius: 4).fill(color).overlay(RoundedRectangle(cornerRadius: 4).stroke(.white, lineWidth: 4))
        case .triangle:
            TriangleShape().fill(color).overlay(TriangleShape().stroke(.white, lineWidth: 4))
        case .star:
            Image(systemName: "star.fill").font(.system(size: 100)).foregroundStyle(color)
        case .heart:
            Image(systemName: "heart.fill").font(.system(size: 100)).foregroundStyle(Color.kidPlayerError)
        case .diamond:
            DiamondShape().fill(color).overlay(DiamondShape().stroke(.white, lineWidth: 4))
        case .oval:
            Ellipse().fill(color).overlay(Ellipse().stroke(.white, lineWidth: 4)).scaleEffect(x: 1, y: 0.65)
        case .rectangle:
            RoundedRectangle(cornerRadius: 4).fill(color).scaleEffect(x: 1, y: 0.6)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(.white, lineWidth: 4).scaleEffect(x: 1, y: 0.6))
        }
    }

    private func answerBtn(_ option: String, correct: String) -> some View {
        let sel = viewModel.selectedAnswer == option
        let isCorr = option == correct
        let show = viewModel.selectedAnswer != nil
        let bg: Color = show && isCorr ? Color.kidPlayerTertiary : (show && sel && !isCorr ? Color.kidPlayerError : Color.kidPlayerPrimary)

        return Button { viewModel.selectAnswer(option) } label: {
            HStack {
                Text(option).font(.system(size: 24, weight: .bold))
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

// MARK: - Custom Shapes

struct TriangleShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

struct DiamondShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.closeSubpath()
        }
    }
}
