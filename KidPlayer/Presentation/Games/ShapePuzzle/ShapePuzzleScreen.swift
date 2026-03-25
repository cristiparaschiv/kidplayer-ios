import SwiftUI
import SwiftData

struct ShapePuzzleScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = ShapePuzzleViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Shape Puzzle", gameId: "shapepuzzle", gameState: viewModel.gameState, onBack: onBack,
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
            Image(systemName: "puzzlepiece.fill").font(.system(size: 80)).foregroundStyle(Color.kidPlayerPrimary)
            Text("Shape Puzzle").font(.largeTitle.weight(.bold))
            Text("Match shapes to their outlines").font(.title3).foregroundStyle(.secondary)
            VStack(spacing: 12) {
                dBtn("Easy", "4 shapes", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "6 shapes", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "8 shapes", .hard, Color.kidPlayerError)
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
            Text("\(viewModel.placedCount) of \(viewModel.totalShapes) placed")
                .font(.headline).padding(.top, KPDimensions.paddingL)

            // Target outlines (top area)
            Text("Tap a shape below, then tap its outline here").font(.subheadline).foregroundStyle(.secondary)

            let cols = min(viewModel.totalShapes, 4)
            let gridCols = Array(repeating: GridItem(.flexible(), spacing: 16), count: cols)

            LazyVGrid(columns: gridCols, spacing: 16) {
                ForEach(viewModel.shapes) { shape in
                    targetOutline(shape: shape)
                }
            }
            .padding(.horizontal, 24)

            Divider().padding(.horizontal, 24)

            // Available shapes (bottom area)
            Text("Available shapes").font(.subheadline.weight(.medium))

            LazyVGrid(columns: gridCols, spacing: 16) {
                ForEach(viewModel.shapes.filter { !$0.isPlaced }) { shape in
                    shapeButton(shape: shape)
                }
            }
            .padding(.horizontal, 24)

            Spacer()
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func targetOutline(shape: PuzzleShape) -> some View {
        Button {
            viewModel.tapTarget(shape.id)
        } label: {
            ZStack {
                if shape.isPlaced {
                    // Filled
                    Image(systemName: shape.kind.sfSymbol)
                        .font(.system(size: 44))
                        .foregroundStyle(shape.color)
                } else {
                    // Outline only
                    Image(systemName: shape.kind.sfSymbol)
                        .font(.system(size: 44))
                        .foregroundStyle(Color.gray.opacity(0.2))
                        .overlay(
                            Image(systemName: shape.kind.sfSymbol.replacingOccurrences(of: ".fill", with: ""))
                                .font(.system(size: 44))
                                .foregroundStyle(Color.gray.opacity(0.5))
                        )
                }
            }
            .frame(width: 80, height: 80)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        viewModel.selectedShapeId == shape.id ? Color.kidPlayerPrimary : Color.gray.opacity(0.3),
                        style: StrokeStyle(lineWidth: viewModel.selectedShapeId == shape.id ? 3 : 1, dash: shape.isPlaced ? [] : [8])
                    )
            )
        }
        .disabled(shape.isPlaced)
    }

    private func shapeButton(shape: PuzzleShape) -> some View {
        Button {
            viewModel.selectShape(shape.id)
        } label: {
            Image(systemName: shape.kind.sfSymbol)
                .font(.system(size: 44))
                .foregroundStyle(shape.color)
                .frame(width: 80, height: 80)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(viewModel.selectedShapeId == shape.id ? Color.kidPlayerPrimary.opacity(0.15) : Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(viewModel.selectedShapeId == shape.id ? Color.kidPlayerPrimary : Color.gray.opacity(0.2), lineWidth: viewModel.selectedShapeId == shape.id ? 3 : 1)
                )
                .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        }
        .scaleEffect(viewModel.selectedShapeId == shape.id ? 1.1 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: viewModel.selectedShapeId)
    }
}
