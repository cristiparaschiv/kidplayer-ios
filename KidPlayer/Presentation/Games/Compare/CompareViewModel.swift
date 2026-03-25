import Foundation
import SwiftUI

enum CompareQuestion: CaseIterable {
    case whichIsMore, whichIsLess

    var text: String {
        switch self {
        case .whichIsMore: "Which is MORE?"
        case .whichIsLess: "Which is LESS?"
        }
    }
}

struct CompareProblem {
    let leftValue: Int
    let rightValue: Int
    let leftEmoji: String
    let rightEmoji: String
    let question: CompareQuestion
    let correctSide: Int  // 0 = left, 1 = right
}

@Observable
final class CompareViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var currentRound = 0
    var totalRounds = 10
    var correctCount = 0
    var currentProblem: CompareProblem?
    var selectedSide: Int? = nil
    var isCorrect: Bool? = nil

    private var gameStartTime = Date()
    private static let emojis = ["⭐", "🍎", "🐟", "🌸", "🎈", "🍪", "🦋", "🐸"]

    private var maxNumber: Int {
        switch difficulty {
        case .easy: 10
        case .medium: 20
        case .hard: 50
        }
    }

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        currentRound = 0; correctCount = 0; selectedSide = nil; isCorrect = nil
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
        nextProblem()
    }

    func nextProblem() {
        currentRound += 1; selectedSide = nil; isCorrect = nil

        var a = Int.random(in: 1...maxNumber)
        var b = Int.random(in: 1...maxNumber)
        while a == b { b = Int.random(in: 1...maxNumber) }

        let question = CompareQuestion.allCases.randomElement()!
        let correctSide: Int
        switch question {
        case .whichIsMore: correctSide = a > b ? 0 : 1
        case .whichIsLess: correctSide = a < b ? 0 : 1
        }

        let emoji = Self.emojis.randomElement()!
        currentProblem = CompareProblem(
            leftValue: a, rightValue: b,
            leftEmoji: emoji, rightEmoji: emoji,
            question: question, correctSide: correctSide
        )
    }

    func selectSide(_ side: Int) {
        guard selectedSide == nil, let problem = currentProblem else { return }
        selectedSide = side
        isCorrect = side == problem.correctSide
        if isCorrect == true { correctCount += 1 }
        gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0)

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            guard self.selectedSide != nil else { return }
            if self.currentRound >= self.totalRounds { self.handleCompletion() }
            else { self.nextProblem() }
        }
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let pct = (correctCount * 100) / totalRounds
        let stars = pct >= 90 ? 3 : (pct >= 70 ? 2 : (pct >= 50 ? 1 : 0))
        gameState = .completed(won: pct >= 50, score: correctCount * 10, stars: stars, moves: totalRounds, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0) }
}
