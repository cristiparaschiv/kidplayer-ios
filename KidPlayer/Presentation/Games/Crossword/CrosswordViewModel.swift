import Foundation
import SwiftUI

struct CrosswordClue: Identifiable {
    let id: String
    let direction: String  // "Across" or "Down"
    let number: Int
    let clue: String
    let answer: String
    let startRow: Int
    let startCol: Int
}

struct CrosswordCell {
    var letter: Character?       // user's input
    var correctLetter: Character // solution
    var isBlocked: Bool
    var clueNumber: Int?
}

@Observable
final class CrosswordViewModel {
    var gameState: GameState = .ready
    var grid: [[CrosswordCell]] = []
    var clues: [CrosswordClue] = []
    var selectedCell: (Int, Int)? = nil
    var filledCount = 0
    var totalLetters = 0
    let gridSize = 7

    private var gameStartTime = Date()

    // Pre-built simple crossword puzzles
    private static let puzzles: [([CrosswordClue], [[String]])] = [
        // Puzzle 1
        ([
            CrosswordClue(id: "1a", direction: "Across", number: 1, clue: "A pet that barks", answer: "DOG", startRow: 0, startCol: 0),
            CrosswordClue(id: "2a", direction: "Across", number: 3, clue: "It shines in the sky", answer: "SUN", startRow: 2, startCol: 0),
            CrosswordClue(id: "3a", direction: "Across", number: 5, clue: "You wear it on your head", answer: "HAT", startRow: 4, startCol: 1),
            CrosswordClue(id: "1d", direction: "Down", number: 1, clue: "Opposite of wet", answer: "DRY", startRow: 0, startCol: 0),
            CrosswordClue(id: "2d", direction: "Down", number: 2, clue: "Not old", answer: "NEW", startRow: 0, startCol: 2),
        ], [
            ["D","O","G",".",".",".","."],
            ["R",".",".",".",".",".","."],
            ["S","U","N",".",".",".","."],
            [".",".",".",".",".",".","." ],
            [".","H","A","T",".",".","."],
            [".",".",".",".",".",".","."],
            [".",".",".",".",".",".","."],
        ]),
        // Puzzle 2
        ([
            CrosswordClue(id: "1a", direction: "Across", number: 1, clue: "A pet that meows", answer: "CAT", startRow: 0, startCol: 0),
            CrosswordClue(id: "2a", direction: "Across", number: 3, clue: "Opposite of hot", answer: "COLD", startRow: 2, startCol: 0),
            CrosswordClue(id: "3a", direction: "Across", number: 5, clue: "A place to sleep", answer: "BED", startRow: 4, startCol: 0),
            CrosswordClue(id: "1d", direction: "Down", number: 1, clue: "A vehicle on roads", answer: "CAR", startRow: 0, startCol: 0),
            CrosswordClue(id: "2d", direction: "Down", number: 2, clue: "Not new", answer: "OLD", startRow: 0, startCol: 2),
        ], [
            ["C","A","T",".",".",".","."],
            ["A",".",".",".",".",".","."],
            ["C","O","L","D",".",".","."],
            [".",".",".",".",".",".","." ],
            ["B","E","D",".",".",".","."],
            [".",".",".",".",".",".","."],
            [".",".",".",".",".",".","."],
        ]),
    ]

    func startNewGame() {
        let (puzzleClues, solution) = Self.puzzles.randomElement()!
        clues = puzzleClues

        grid = (0..<gridSize).map { row in
            (0..<gridSize).map { col in
                let ch = solution[row][col]
                let char = ch.first ?? "."
                let isBlocked = char == "."
                // Find clue number for this cell
                let clueNum = puzzleClues.first(where: { $0.startRow == row && $0.startCol == col })?.number
                return CrosswordCell(letter: nil, correctLetter: char, isBlocked: isBlocked, clueNumber: clueNum)
            }
        }

        totalLetters = grid.flatMap { $0 }.filter { !$0.isBlocked }.count
        filledCount = 0
        selectedCell = nil
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    func tapCell(_ row: Int, _ col: Int) {
        guard gameState.isPlaying else { return }
        guard !grid[row][col].isBlocked else { return }
        selectedCell = (row, col)
    }

    func inputLetter(_ letter: Character) {
        guard let (row, col) = selectedCell, gameState.isPlaying else { return }
        let upper = Character(letter.uppercased())

        if upper == grid[row][col].correctLetter {
            if grid[row][col].letter == nil { filledCount += 1 }
            grid[row][col].letter = upper
            gameState = .playing(score: filledCount * 5, moves: filledCount, timeElapsedMs: 0)

            // Auto-advance to next empty cell
            advanceSelection()

            if filledCount >= totalLetters { handleCompletion() }
        }
        // Wrong letter: just don't place it (silent feedback)
    }

    func clearCell() {
        guard let (row, col) = selectedCell else { return }
        if grid[row][col].letter != nil {
            grid[row][col].letter = nil
            filledCount -= 1
        }
    }

    private func advanceSelection() {
        guard let (row, col) = selectedCell else { return }
        // Try right, then down, then wrap
        for c in (col+1)..<gridSize {
            if !grid[row][c].isBlocked && grid[row][c].letter == nil {
                selectedCell = (row, c); return
            }
        }
        for r in (row+1)..<gridSize {
            for c in 0..<gridSize {
                if !grid[r][c].isBlocked && grid[r][c].letter == nil {
                    selectedCell = (r, c); return
                }
            }
        }
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let stars = 3 // Completing crossword = 3 stars
        gameState = .completed(won: true, score: totalLetters * 5, stars: stars, moves: totalLetters, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: filledCount * 5, moves: filledCount, timeElapsedMs: 0) }
}

private extension Array where Element == String {
    subscript(safe index: Int) -> String {
        index < count ? self[index] : "."
    }
}
