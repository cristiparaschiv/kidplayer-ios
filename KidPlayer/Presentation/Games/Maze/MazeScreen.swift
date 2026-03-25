import SwiftUI
import SwiftData

struct MazeScreen: View {
    @Environment(\.modelContext) private var modelContext
    let onBack: () -> Void
    @State private var viewModel = MazeViewModel()

    var body: some View {
        GameScaffold(
            gameName: "Maze - Level \(viewModel.level)",
            gameId: "maze", gameState: viewModel.gameState, onBack: onBack,
            onPause: { viewModel.pause() }, onResume: { viewModel.resume() },
            onRestart: { viewModel.startGame() }
        ) {
            if viewModel.gameState == .ready {
                VStack(spacing: 24) {
                    Spacer()
                    Text("🏰").font(.system(size: 80))
                    Text("Maze").font(.largeTitle.weight(.bold))
                    Text("Navigate through 8 levels!").font(.title3).foregroundStyle(.secondary)
                    Button { viewModel.startGame() } label: {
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
                Text("Level \(viewModel.level)/\(viewModel.maxLevel)").font(.headline)
                Spacer()
                Text("\(viewModel.moves) moves").font(.headline).foregroundStyle(.secondary)
            }
            .padding(.horizontal, KPDimensions.paddingL)
            .padding(.top, KPDimensions.paddingS)

            // Maze canvas
            GeometryReader { geo in
                let size = min(geo.size.width - 32, geo.size.height - 120)
                mazeCanvas(size: size)
                    .frame(width: size, height: size)
                    .position(x: geo.size.width / 2, y: size / 2 + 8)
            }

            // Direction controls
            directionControls
                .padding(.bottom, KPDimensions.paddingL)
        }
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    if abs(dx) > abs(dy) {
                        viewModel.move(dx > 0 ? .right : .left)
                    } else {
                        viewModel.move(dy > 0 ? .down : .up)
                    }
                }
        )
    }

    // MARK: - Maze Canvas

    private func mazeCanvas(size: CGFloat) -> some View {
        let rows = viewModel.mazeRows
        let cols = viewModel.mazeCols
        let cellSize = size / CGFloat(max(rows, cols))
        let wallWidth: CGFloat = 3

        return Canvas { context, canvasSize in
            // Draw walls
            for r in 0..<rows {
                for c in 0..<cols {
                    guard r < viewModel.grid.count && c < viewModel.grid[r].count else { continue }
                    let cell = viewModel.grid[r][c]
                    let x = CGFloat(c) * cellSize
                    let y = CGFloat(r) * cellSize

                    let wallColor = Color.kidPlayerTextPrimary.opacity(0.7)

                    if cell.topWall {
                        var path = Path()
                        path.move(to: CGPoint(x: x, y: y))
                        path.addLine(to: CGPoint(x: x + cellSize, y: y))
                        context.stroke(path, with: .color(wallColor), lineWidth: wallWidth)
                    }
                    if cell.leftWall {
                        var path = Path()
                        path.move(to: CGPoint(x: x, y: y))
                        path.addLine(to: CGPoint(x: x, y: y + cellSize))
                        context.stroke(path, with: .color(wallColor), lineWidth: wallWidth)
                    }
                    if cell.bottomWall && r == rows - 1 {
                        var path = Path()
                        path.move(to: CGPoint(x: x, y: y + cellSize))
                        path.addLine(to: CGPoint(x: x + cellSize, y: y + cellSize))
                        context.stroke(path, with: .color(wallColor), lineWidth: wallWidth)
                    }
                    if cell.rightWall && c == cols - 1 {
                        var path = Path()
                        path.move(to: CGPoint(x: x + cellSize, y: y))
                        path.addLine(to: CGPoint(x: x + cellSize, y: y + cellSize))
                        context.stroke(path, with: .color(wallColor), lineWidth: wallWidth)
                    }
                }
            }

            // Draw goal
            let gx = CGFloat(viewModel.goalPos.col) * cellSize + cellSize * 0.15
            let gy = CGFloat(viewModel.goalPos.row) * cellSize + cellSize * 0.15
            let emojiSize = cellSize * 0.7
            context.draw(Text(viewModel.goalEmoji).font(.system(size: emojiSize)), at: CGPoint(x: gx + emojiSize / 2, y: gy + emojiSize / 2))

            // Draw player
            let px = CGFloat(viewModel.playerPos.col) * cellSize + cellSize * 0.15
            let py = CGFloat(viewModel.playerPos.row) * cellSize + cellSize * 0.15
            context.draw(Text(viewModel.playerEmoji).font(.system(size: emojiSize)), at: CGPoint(x: px + emojiSize / 2, y: py + emojiSize / 2))
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.1), radius: 6, y: 3)
    }

    // MARK: - Direction Controls

    private var directionControls: some View {
        VStack(spacing: 8) {
            Button { viewModel.move(.up) } label: {
                Image(systemName: "chevron.up").font(.system(size: 28, weight: .bold))
                    .frame(width: 64, height: 64).background(Color.kidPlayerPrimary).foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            HStack(spacing: 48) {
                Button { viewModel.move(.left) } label: {
                    Image(systemName: "chevron.left").font(.system(size: 28, weight: .bold))
                        .frame(width: 64, height: 64).background(Color.kidPlayerPrimary).foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                Button { viewModel.move(.right) } label: {
                    Image(systemName: "chevron.right").font(.system(size: 28, weight: .bold))
                        .frame(width: 64, height: 64).background(Color.kidPlayerPrimary).foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            Button { viewModel.move(.down) } label: {
                Image(systemName: "chevron.down").font(.system(size: 28, weight: .bold))
                    .frame(width: 64, height: 64).background(Color.kidPlayerPrimary).foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }
}
