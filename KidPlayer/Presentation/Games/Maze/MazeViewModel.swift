import Foundation

@Observable
final class MazeViewModel {
    var grid: [[MazeCell]] = []
    var playerPos = MazePosition(row: 0, col: 0)
    var goalPos = MazePosition(row: 0, col: 0)
    var gameState: GameState = .ready
    var level = 1
    var maxLevel = 8
    var moves = 0
    var totalMoves = 0

    private var gameStartTime = Date()

    static let characterPairs: [(String, String)] = [
        ("🐱", "🐟"), ("🐶", "🦴"), ("🐸", "🪲"), ("🐰", "🥕"),
        ("🐻", "🍯"), ("🐵", "🍌"), ("🦊", "🐔"), ("🐧", "❄️"),
    ]

    var mazeRows: Int {
        switch level {
        case 1, 2: 5
        case 3, 4: 6
        case 5, 6: 7
        default: 8
        }
    }

    var mazeCols: Int { mazeRows }

    var playerEmoji: String { Self.characterPairs[min(level - 1, Self.characterPairs.count - 1)].0 }
    var goalEmoji: String { Self.characterPairs[min(level - 1, Self.characterPairs.count - 1)].1 }

    func startGame() {
        level = 1; totalMoves = 0
        gameStartTime = Date()
        generateMaze()
    }

    func generateMaze() {
        let rows = mazeRows; let cols = mazeCols
        grid = MazeGenerator.generate(rows: rows, cols: cols)
        playerPos = MazePosition(row: 0, col: 0)
        goalPos = MazePosition(row: rows - 1, col: cols - 1)
        moves = 0
        gameState = .playing(score: (level - 1) * 100, moves: totalMoves, timeElapsedMs: 0)
    }

    func move(_ direction: MazeDirection) {
        guard gameState.isPlaying else { return }
        let cell = grid[playerPos.row][playerPos.col]

        // Check wall
        let blocked: Bool
        switch direction {
        case .up: blocked = cell.topWall
        case .down: blocked = cell.bottomWall
        case .left: blocked = cell.leftWall
        case .right: blocked = cell.rightWall
        }
        guard !blocked else { return }

        let newRow = playerPos.row + direction.offset.row
        let newCol = playerPos.col + direction.offset.col
        guard newRow >= 0 && newRow < mazeRows && newCol >= 0 && newCol < mazeCols else { return }

        playerPos = MazePosition(row: newRow, col: newCol)
        moves += 1; totalMoves += 1

        // Check goal
        if playerPos == goalPos {
            if level >= maxLevel {
                handleCompletion()
            } else {
                level += 1
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(500))
                    self.generateMaze()
                }
            }
        }
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let avgMoves = totalMoves / maxLevel
        let stars: Int
        if avgMoves <= mazeRows { stars = 3 }
        else if avgMoves <= mazeRows * 2 { stars = 2 }
        else { stars = 1 }
        gameState = .completed(won: true, score: maxLevel * 100, stars: stars, moves: totalMoves, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: (level - 1) * 100, moves: totalMoves, timeElapsedMs: 0) }
}
