import SwiftUI
import SwiftData

struct SudokuScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = SudokuViewModel()
    @State private var showDifficultyPicker = true

    var body: some View {
        GameScaffold(
            gameName: "Sudoku", gameId: "sudoku", gameState: viewModel.gameState, onBack: onBack,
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
            Text("🔢").font(.system(size: 80))
            Text("Sudoku").font(.largeTitle.weight(.bold))
            Text("Fill the grid - no repeats in rows or columns!").font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(spacing: 12) {
                dBtn("Easy", "4×4 grid", .easy, Color.kidPlayerTertiary)
                dBtn("Medium", "6×6 grid", .medium, Color.kidPlayerSecondary)
                dBtn("Hard", "4×4 fewer clues", .hard, Color.kidPlayerError)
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
            HStack {
                Button { viewModel.useHint() } label: {
                    Label("Hint", systemImage: "lightbulb.fill")
                }.buttonStyle(.bordered).tint(Color.kidPlayerSecondary)
                Spacer()
                Button { viewModel.clearCell() } label: {
                    Label("Clear", systemImage: "eraser")
                }.buttonStyle(.bordered)
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.top, KPDimensions.paddingS)

            Spacer()

            // Grid
            let cellSize: CGFloat = viewModel.gridSize <= 4 ? 80 : 56

            VStack(spacing: 0) {
                ForEach(0..<viewModel.gridSize, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<viewModel.gridSize, id: \.self) { col in
                            sudokuCell(row: row, col: col, size: cellSize)
                        }
                    }
                }
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .shadow(color: .black.opacity(0.1), radius: 6, y: 3)

            Spacer()

            // Number pad
            HStack(spacing: 12) {
                ForEach(1...viewModel.gridSize, id: \.self) { num in
                    Button { viewModel.inputNumber(num) } label: {
                        Text("\(num)")
                            .font(.system(size: 24, weight: .bold))
                            .frame(width: 52, height: 52)
                            .foregroundStyle(.white)
                            .background(Color.kidPlayerPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            .padding(.bottom, KPDimensions.paddingL)
        }
    }

    private func sudokuCell(row: Int, col: Int, size: CGFloat) -> some View {
        let val = viewModel.grid[row][col]
        let given = viewModel.isGiven[row][col]
        let isSel = viewModel.selectedCell?.0 == row && viewModel.selectedCell?.1 == col
        let hasConflict = viewModel.conflicts.contains("\(row),\(col)")

        let bg: Color
        if isSel { bg = Color.kidPlayerPrimary.opacity(0.3) }
        else if hasConflict { bg = Color.kidPlayerError.opacity(0.15) }
        else if given { bg = Color.gray.opacity(0.08) }
        else { bg = Color.white }

        return ZStack {
            Rectangle().fill(bg)
            Rectangle().stroke(Color.gray.opacity(0.4), lineWidth: 1)

            if val != 0 {
                Text("\(val)")
                    .font(.system(size: size * 0.5, weight: given ? .bold : .medium))
                    .foregroundStyle(given ? .primary : (hasConflict ? Color.kidPlayerError : Color.kidPlayerPrimary))
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .onTapGesture {
            if !given {
                viewModel.tapCell(row, col)
            }
        }
    }
}
