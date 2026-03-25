import Foundation
import SwiftUI

enum GemType: Int, CaseIterable {
    case red, blue, green, yellow, purple, orange

    var color: Color {
        switch self {
        case .red: .red
        case .blue: .blue
        case .green: .green
        case .yellow: .yellow
        case .purple: .purple
        case .orange: .orange
        }
    }

    var emoji: String {
        switch self {
        case .red: "🔴"
        case .blue: "🔵"
        case .green: "🟢"
        case .yellow: "🟡"
        case .purple: "🟣"
        case .orange: "🟠"
        }
    }
}

struct Gem: Identifiable, Equatable {
    let id: UUID = UUID()
    var type: GemType
    var row: Int
    var col: Int
}

@Observable
final class Match3ViewModel {
    var gameState: GameState = .ready
    var grid: [[Gem]] = []
    var score = 0
    var movesLeft = 20
    var selectedGem: (Int, Int)? = nil
    let rows = 6
    let cols = 6

    private var gameStartTime = Date()

    func startNewGame() {
        score = 0
        movesLeft = 20
        selectedGem = nil
        generateGrid()
        // Remove any initial matches
        while processMatches() { fillGaps() }
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    private func generateGrid() {
        grid = (0..<rows).map { row in
            (0..<cols).map { col in
                Gem(type: GemType.allCases.randomElement()!, row: row, col: col)
            }
        }
    }

    func tapGem(row: Int, col: Int) {
        guard gameState.isPlaying, movesLeft > 0 else { return }

        if let (sr, sc) = selectedGem {
            if isAdjacent(sr, sc, row, col) {
                // Attempt swap
                swapGems(sr, sc, row, col)
                if processMatches() {
                    movesLeft -= 1
                    fillAndProcess()
                    gameState = .playing(score: score, moves: 20 - movesLeft, timeElapsedMs: 0)
                    if movesLeft <= 0 { handleCompletion() }
                } else {
                    // Swap back - no match
                    swapGems(sr, sc, row, col)
                }
                selectedGem = nil
            } else {
                selectedGem = (row, col)
            }
        } else {
            selectedGem = (row, col)
        }
    }

    private func isAdjacent(_ r1: Int, _ c1: Int, _ r2: Int, _ c2: Int) -> Bool {
        abs(r1 - r2) + abs(c1 - c2) == 1
    }

    private func swapGems(_ r1: Int, _ c1: Int, _ r2: Int, _ c2: Int) {
        let temp = grid[r1][c1].type
        grid[r1][c1].type = grid[r2][c2].type
        grid[r2][c2].type = temp
    }

    // MARK: - Match Detection & Processing

    @discardableResult
    private func processMatches() -> Bool {
        var matched = Set<String>()

        // Check horizontal
        for r in 0..<rows {
            var run = 1
            for c in 1..<cols {
                if grid[r][c].type == grid[r][c-1].type {
                    run += 1
                } else {
                    if run >= 3 {
                        for k in (c - run)..<c { matched.insert("\(r),\(k)") }
                    }
                    run = 1
                }
            }
            if run >= 3 {
                for k in (cols - run)..<cols { matched.insert("\(r),\(k)") }
            }
        }

        // Check vertical
        for c in 0..<cols {
            var run = 1
            for r in 1..<rows {
                if grid[r][c].type == grid[r-1][c].type {
                    run += 1
                } else {
                    if run >= 3 {
                        for k in (r - run)..<r { matched.insert("\(k),\(c)") }
                    }
                    run = 1
                }
            }
            if run >= 3 {
                for k in (rows - run)..<rows { matched.insert("\(k),\(c)") }
            }
        }

        if matched.isEmpty { return false }

        // Score: 3=30, 4=50, 5+=100
        let count = matched.count
        if count >= 5 { score += 100 }
        else if count >= 4 { score += 50 }
        else { score += 30 }

        // Remove matched gems (set to random new type temporarily)
        for key in matched {
            let parts = key.split(separator: ",")
            let r = Int(parts[0])!
            let c = Int(parts[1])!
            grid[r][c].type = GemType.allCases.randomElement()!
        }

        return true
    }

    private func fillGaps() {
        // In a simple version, we just randomize matched positions
        // (full gravity implementation would shift columns down)
        for r in 0..<rows {
            for c in 0..<cols {
                grid[r][c] = Gem(type: grid[r][c].type, row: r, col: c)
            }
        }
    }

    private func fillAndProcess() {
        fillGaps()
        // Chain reactions
        var chains = 0
        while processMatches() {
            fillGaps()
            chains += 1
            if chains > 10 { break } // safety
        }
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let stars: Int
        if score >= 500 { stars = 3 }
        else if score >= 300 { stars = 2 }
        else if score >= 100 { stars = 1 }
        else { stars = 0 }
        gameState = .completed(won: score >= 100, score: score, stars: stars, moves: 20, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: score, moves: 20 - movesLeft, timeElapsedMs: 0) }
}
