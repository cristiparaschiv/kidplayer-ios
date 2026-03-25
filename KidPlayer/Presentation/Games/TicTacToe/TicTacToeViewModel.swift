import Foundation

enum CellState: Equatable {
    case empty, x, o

    var symbol: String {
        switch self {
        case .empty: ""
        case .x: "X"
        case .o: "O"
        }
    }
}

enum GameResult: Equatable {
    case playing
    case win(CellState, [Int])  // winner + winning cell indices
    case draw
}

@Observable
final class TicTacToeViewModel {
    var board: [CellState] = Array(repeating: .empty, count: 9)
    var gameState: GameState = .ready
    var currentTurn: CellState = .x  // Player is always X, goes first
    var result: GameResult = .playing
    var playerScore = 0
    var aiScore = 0
    var draws = 0
    var moves = 0

    private let winPatterns: [[Int]] = [
        [0, 1, 2], [3, 4, 5], [6, 7, 8], // rows
        [0, 3, 6], [1, 4, 7], [2, 5, 8], // columns
        [0, 4, 8], [2, 4, 6]             // diagonals
    ]

    func startNewGame() {
        board = Array(repeating: .empty, count: 9)
        currentTurn = .x
        result = .playing
        moves = 0
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    // MARK: - Player Move

    func onCellTap(_ index: Int) {
        guard gameState.isPlaying else { return }
        guard board[index] == .empty else { return }
        guard currentTurn == .x else { return }
        guard result == .playing else { return }

        // Place player's X
        board[index] = .x
        moves += 1

        if let winResult = checkWin() {
            result = winResult
            handleGameEnd()
            return
        }

        if isDraw() {
            result = .draw
            handleGameEnd()
            return
        }

        // AI's turn
        currentTurn = .o
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            aiMove()
        }
    }

    // MARK: - AI Move

    private func aiMove() {
        guard result == .playing else { return }

        let move = findBestAIMove()
        board[move] = .o
        moves += 1

        if let winResult = checkWin() {
            result = winResult
            handleGameEnd()
            return
        }

        if isDraw() {
            result = .draw
            handleGameEnd()
            return
        }

        currentTurn = .x
    }

    /// Simple AI: try to win, then block, then take center, then random
    private func findBestAIMove() -> Int {
        // 1. Try to win
        if let winMove = findWinningMove(for: .o) { return winMove }

        // 2. Block player from winning
        if let blockMove = findWinningMove(for: .x) { return blockMove }

        // 3. Take center if available
        if board[4] == .empty { return 4 }

        // 4. Take a corner
        let corners = [0, 2, 6, 8].filter { board[$0] == .empty }
        if let corner = corners.randomElement() { return corner }

        // 5. Take any available
        let available = board.indices.filter { board[$0] == .empty }
        return available.randomElement() ?? 0
    }

    private func findWinningMove(for player: CellState) -> Int? {
        for pattern in winPatterns {
            let cells = pattern.map { board[$0] }
            let playerCount = cells.filter { $0 == player }.count
            let emptyCount = cells.filter { $0 == .empty }.count

            if playerCount == 2 && emptyCount == 1 {
                // Found a winning opportunity - return the empty cell
                if let emptyIndex = pattern.first(where: { board[$0] == .empty }) {
                    return emptyIndex
                }
            }
        }
        return nil
    }

    // MARK: - Win / Draw Detection

    private func checkWin() -> GameResult? {
        for pattern in winPatterns {
            let cells = pattern.map { board[$0] }
            if cells.allSatisfy({ $0 == .x }) {
                return .win(.x, pattern)
            }
            if cells.allSatisfy({ $0 == .o }) {
                return .win(.o, pattern)
            }
        }
        return nil
    }

    private func isDraw() -> Bool {
        board.allSatisfy { $0 != .empty }
    }

    // MARK: - Game End

    private func handleGameEnd() {
        let won: Bool
        let score: Int

        switch result {
        case .win(.x, _):
            won = true
            score = 100
            playerScore += 1
        case .win(.o, _):
            won = false
            score = 0
            aiScore += 1
        case .draw:
            won = false
            score = 50
            draws += 1
        default:
            return
        }

        let stars: Int
        if won {
            stars = moves <= 5 ? 3 : (moves <= 7 ? 2 : 1)
        } else if case .draw = result {
            stars = 1
        } else {
            stars = 0
        }

        gameState = .completed(won: won, score: score, stars: stars, moves: moves, timeElapsedMs: 0)
    }

    func pause() {
        gameState = .paused
    }

    func resume() {
        gameState = .playing(score: 0, moves: moves, timeElapsedMs: 0)
    }
}
