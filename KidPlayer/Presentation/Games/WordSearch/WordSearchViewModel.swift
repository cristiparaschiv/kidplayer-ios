import Foundation
import SwiftUI

struct WordSearchPuzzle {
    var grid: [[Character]]
    let words: [String]
    var foundWords: Set<String> = []
    let size: Int
}

@Observable
final class WordSearchViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var puzzle: WordSearchPuzzle?
    var firstTap: (Int, Int)? = nil
    var foundCount = 0
    var moves = 0

    private var gameStartTime = Date()

    private static let wordBank: [String] = [
        "CAT", "DOG", "SUN", "HAT", "BUS", "CUP", "BED", "PEN",
        "FISH", "BIRD", "TREE", "STAR", "CAKE", "FROG", "MOON",
        "APPLE", "HOUSE", "WATER", "HORSE", "CLOUD",
    ]

    private var gridSize: Int {
        switch difficulty { case .easy: 8; case .medium: 10; case .hard: 10 }
    }

    private var wordCount: Int {
        switch difficulty { case .easy: 3; case .medium: 4; case .hard: 5 }
    }

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        firstTap = nil; foundCount = 0; moves = 0
        gameStartTime = Date()
        generatePuzzle()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    private func generatePuzzle() {
        let size = gridSize
        var grid = Array(repeating: Array(repeating: Character(" "), count: size), count: size)

        // Select words that fit
        let maxLen = difficulty == .easy ? 4 : 5
        let candidates = Self.wordBank.filter { $0.count <= maxLen }.shuffled()
        var placedWords: [String] = []

        for word in candidates {
            if placedWords.count >= wordCount { break }
            if placeWord(word, in: &grid, size: size) {
                placedWords.append(word)
            }
        }

        // Fill empty cells with random letters
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        for r in 0..<size {
            for c in 0..<size {
                if grid[r][c] == " " { grid[r][c] = letters.randomElement()! }
            }
        }

        puzzle = WordSearchPuzzle(grid: grid, words: placedWords, size: size)
    }

    private func placeWord(_ word: String, in grid: inout [[Character]], size: Int) -> Bool {
        let chars = Array(word)
        let directions: [(Int, Int)]
        switch difficulty {
        case .easy: directions = [(0, 1), (1, 0)] // horizontal, vertical only
        case .medium: directions = [(0, 1), (1, 0)]
        case .hard: directions = [(0, 1), (1, 0), (1, 1), (1, -1)] // + diagonals
        }

        for _ in 0..<100 { // attempts
            let dir = directions.randomElement()!
            let maxR = size - (dir.0 == 0 ? 1 : chars.count)
            let maxC: Int
            if dir.1 > 0 { maxC = size - chars.count }
            else if dir.1 < 0 { maxC = size - 1 }
            else { maxC = size - 1 }
            let minC = dir.1 < 0 ? chars.count - 1 : 0

            guard maxR >= 0 && maxC >= minC else { continue }
            let startR = Int.random(in: 0...maxR)
            let startC = Int.random(in: minC...maxC)

            // Check fit
            var canPlace = true
            for i in 0..<chars.count {
                let r = startR + i * dir.0
                let c = startC + i * dir.1
                if r < 0 || r >= size || c < 0 || c >= size { canPlace = false; break }
                if grid[r][c] != " " && grid[r][c] != chars[i] { canPlace = false; break }
            }

            if canPlace {
                for i in 0..<chars.count {
                    grid[startR + i * dir.0][startC + i * dir.1] = chars[i]
                }
                return true
            }
        }
        return false
    }

    // MARK: - Selection

    func tapCell(_ row: Int, _ col: Int) {
        guard gameState.isPlaying, let puzzle else { return }

        if let first = firstTap {
            // Second tap - check if valid word selection
            moves += 1
            let word = extractWord(from: first, to: (row, col), in: puzzle.grid, size: puzzle.size)
            if let word, puzzle.words.contains(word) && !puzzle.foundWords.contains(word) {
                self.puzzle?.foundWords.insert(word)
                foundCount += 1
                gameState = .playing(score: foundCount * 10, moves: moves, timeElapsedMs: 0)

                if foundCount >= puzzle.words.count { handleCompletion() }
            }
            firstTap = nil
        } else {
            firstTap = (row, col)
        }
    }

    private func extractWord(from start: (Int, Int), to end: (Int, Int), in grid: [[Character]], size: Int) -> String? {
        let dr = end.0 - start.0
        let dc = end.1 - start.1
        let length = max(abs(dr), abs(dc)) + 1
        guard length >= 2 else { return nil }

        // Must be horizontal, vertical, or diagonal
        let stepR = dr == 0 ? 0 : dr / abs(dr)
        let stepC = dc == 0 ? 0 : dc / abs(dc)
        if stepR != 0 && stepC != 0 && abs(dr) != abs(dc) { return nil } // not diagonal
        if stepR == 0 && stepC == 0 { return nil }

        var word = ""
        for i in 0..<length {
            let r = start.0 + i * stepR
            let c = start.1 + i * stepC
            guard r >= 0 && r < size && c >= 0 && c < size else { return nil }
            word.append(grid[r][c])
        }

        // Also check reversed
        let reversed = String(word.reversed())
        return word
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let stars: Int
        if moves <= (puzzle?.words.count ?? 3) * 2 { stars = 3 }
        else if moves <= (puzzle?.words.count ?? 3) * 4 { stars = 2 }
        else { stars = 1 }
        gameState = .completed(won: true, score: foundCount * 10, stars: stars, moves: moves, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: foundCount * 10, moves: moves, timeElapsedMs: 0) }
}
