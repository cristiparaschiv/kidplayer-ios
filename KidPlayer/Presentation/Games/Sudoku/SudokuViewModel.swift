import Foundation

@Observable
final class SudokuViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var grid: [[Int]] = []        // 0 = empty
    var solution: [[Int]] = []
    var isGiven: [[Bool]] = []    // true = pre-filled, can't change
    var selectedCell: (Int, Int)? = nil
    var conflicts: Set<String> = []
    var filledCount = 0
    var totalEmpty = 0
    var gridSize = 4

    private var gameStartTime = Date()

    // Pre-built puzzles for each size
    private static let puzzles4x4: [([[Int]], [[Int]])] = [
        ([[1,2,3,4],[3,4,1,2],[2,1,4,3],[4,3,2,1]],
         [[1,0,3,0],[0,4,0,2],[2,0,0,3],[0,3,2,0]]),
        ([[2,1,4,3],[4,3,2,1],[1,2,3,4],[3,4,1,2]],
         [[0,1,4,0],[4,0,0,1],[0,2,0,4],[3,0,1,0]]),
        ([[3,4,1,2],[1,2,3,4],[4,3,2,1],[2,1,4,3]],
         [[3,0,1,0],[0,2,0,4],[4,0,2,0],[0,1,0,3]]),
    ]

    private static let puzzles6x6: [([[Int]], [[Int]])] = [
        ([[1,2,3,4,5,6],[4,5,6,1,2,3],[2,1,4,3,6,5],[5,6,1,2,3,4],[3,4,5,6,1,2],[6,3,2,5,4,1]],
         [[0,2,0,4,0,6],[4,0,6,0,2,0],[0,1,0,3,0,5],[5,0,1,0,3,0],[0,4,0,6,0,2],[6,0,2,0,4,0]]),
    ]

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }

        switch self.difficulty {
        case .easy:
            gridSize = 4
            let (sol, puz) = Self.puzzles4x4.randomElement()!
            solution = sol; grid = puz
        case .medium:
            gridSize = 6
            let (sol, puz) = Self.puzzles6x6.randomElement()!
            solution = sol; grid = puz
        case .hard:
            gridSize = 4 // Use 4x4 with fewer givens for "hard"
            let (sol, _) = Self.puzzles4x4.randomElement()!
            solution = sol
            grid = sol.map { row in row.map { Int.random(in: 0...2) == 0 ? $0 : 0 } }
            // Ensure at least some givens
            for r in 0..<gridSize { if grid[r].allSatisfy({ $0 == 0 }) { grid[r][0] = sol[r][0] } }
        }

        isGiven = grid.map { $0.map { $0 != 0 } }
        totalEmpty = grid.flatMap { $0 }.filter { $0 == 0 }.count
        filledCount = 0
        conflicts = []
        selectedCell = nil
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    func tapCell(_ row: Int, _ col: Int) {
        guard gameState.isPlaying, !isGiven[row][col] else { return }
        selectedCell = (row, col)
    }

    func inputNumber(_ num: Int) {
        guard let (row, col) = selectedCell, gameState.isPlaying else { return }
        guard !isGiven[row][col] else { return }

        let wasEmpty = grid[row][col] == 0
        grid[row][col] = num

        // Check conflicts
        checkConflicts()

        if wasEmpty && num != 0 { filledCount += 1 }
        else if !wasEmpty && num == 0 { filledCount -= 1 }

        gameState = .playing(score: filledCount * 5, moves: filledCount, timeElapsedMs: 0)

        // Check completion
        if filledCount >= totalEmpty && conflicts.isEmpty && grid == solution {
            handleCompletion()
        }
    }

    func clearCell() {
        guard let (row, col) = selectedCell else { return }
        if !isGiven[row][col] && grid[row][col] != 0 {
            grid[row][col] = 0
            filledCount -= 1
            checkConflicts()
        }
    }

    func useHint() {
        // Find first empty cell and fill it
        for r in 0..<gridSize {
            for c in 0..<gridSize {
                if grid[r][c] == 0 {
                    grid[r][c] = solution[r][c]
                    isGiven[r][c] = true
                    filledCount += 1
                    totalEmpty -= 1
                    checkConflicts()
                    gameState = .playing(score: filledCount * 5, moves: filledCount, timeElapsedMs: 0)
                    if filledCount >= totalEmpty && conflicts.isEmpty { handleCompletion() }
                    return
                }
            }
        }
    }

    private func checkConflicts() {
        conflicts = []
        for r in 0..<gridSize {
            for c in 0..<gridSize {
                let val = grid[r][c]
                guard val != 0 else { continue }
                // Check row
                for c2 in 0..<gridSize where c2 != c && grid[r][c2] == val {
                    conflicts.insert("\(r),\(c)"); conflicts.insert("\(r),\(c2)")
                }
                // Check column
                for r2 in 0..<gridSize where r2 != r && grid[r2][c] == val {
                    conflicts.insert("\(r),\(c)"); conflicts.insert("\(r2),\(c)")
                }
            }
        }
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        gameState = .completed(won: true, score: totalEmpty * 10, stars: 3, moves: filledCount, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: filledCount * 5, moves: filledCount, timeElapsedMs: 0) }
}
