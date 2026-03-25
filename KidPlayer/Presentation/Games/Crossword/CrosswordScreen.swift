import SwiftUI
import SwiftData

struct CrosswordScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = CrosswordViewModel()

    var body: some View {
        GameScaffold(
            gameName: "Crossword", gameId: "crossword", gameState: viewModel.gameState, onBack: onBack,
            onPause: { viewModel.pause() }, onResume: { viewModel.resume() },
            onRestart: { viewModel.startNewGame() }
        ) {
            if viewModel.gameState == .ready {
                VStack(spacing: 24) {
                    Spacer()
                    Text("📝").font(.system(size: 80))
                    Text("Crossword").font(.largeTitle.weight(.bold))
                    Text("Fill in the crossword puzzle!").font(.title3).foregroundStyle(.secondary)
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
        HStack(spacing: KPDimensions.spacingL) {
            VStack(spacing: KPDimensions.spacingM) {
                // Grid
                crosswordGrid
                // Keyboard
                letterKeyboard
            }

            // Clues
            cluesList
        }
        .padding(.horizontal, KPDimensions.paddingL)
        .padding(.top, KPDimensions.paddingS)
    }

    private var crosswordGrid: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height - 200)
            let cellSize = size / CGFloat(viewModel.gridSize)

            VStack(spacing: 0) {
                ForEach(0..<viewModel.gridSize, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<viewModel.gridSize, id: \.self) { col in
                            let cell = viewModel.grid[row][col]
                            let isSel = viewModel.selectedCell?.0 == row && viewModel.selectedCell?.1 == col

                            Button { viewModel.tapCell(row, col) } label: {
                                ZStack(alignment: .topLeading) {
                                    Rectangle()
                                        .fill(cell.isBlocked ? Color.gray.opacity(0.3) : (isSel ? Color.kidPlayerPrimary.opacity(0.2) : Color.white))
                                        .overlay(Rectangle().stroke(Color.gray.opacity(0.4), lineWidth: 1))

                                    if let num = cell.clueNumber {
                                        Text("\(num)").font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(.secondary).padding(2)
                                    }

                                    if let letter = cell.letter {
                                        Text(String(letter))
                                            .font(.system(size: cellSize * 0.5, weight: .bold))
                                            .foregroundStyle(Color.kidPlayerPrimary)
                                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    }
                                }
                                .frame(width: cellSize, height: cellSize)
                            }
                            .buttonStyle(.plain)
                            .disabled(cell.isBlocked)
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: size / 2)
        }
    }

    private var letterKeyboard: some View {
        let rows: [[Character]] = [
            Array("QWERTYUIOP"),
            Array("ASDFGHJKL"),
            Array("ZXCVBNM")
        ]
        return VStack(spacing: 6) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(row, id: \.self) { letter in
                        Button { viewModel.inputLetter(letter) } label: {
                            Text(String(letter))
                                .font(.system(size: 16, weight: .bold))
                                .frame(width: 36, height: 40)
                                .background(Color.kidPlayerPrimary)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                    }
                }
            }
        }
    }

    private var cluesList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Clues").font(.title3.weight(.bold)).padding(.top, KPDimensions.paddingL)

                let across = viewModel.clues.filter { $0.direction == "Across" }
                let down = viewModel.clues.filter { $0.direction == "Down" }

                if !across.isEmpty {
                    Text("Across").font(.headline).foregroundStyle(Color.kidPlayerPrimary)
                    ForEach(across) { clue in
                        Text("\(clue.number). \(clue.clue)").font(.subheadline)
                    }
                }

                if !down.isEmpty {
                    Text("Down").font(.headline).foregroundStyle(Color.kidPlayerSecondary).padding(.top, 8)
                    ForEach(down) { clue in
                        Text("\(clue.number). \(clue.clue)").font(.subheadline)
                    }
                }
            }
            .padding(.horizontal, 8)
        }
        .frame(width: 200)
    }
}
