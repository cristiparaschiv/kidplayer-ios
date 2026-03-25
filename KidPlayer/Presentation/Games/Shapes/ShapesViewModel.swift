import Foundation
import SwiftUI

enum ShapeKind: String, CaseIterable {
    case circle, square, triangle, star, heart, diamond, oval, rectangle

    var displayName: String { rawValue.capitalized }

    static func forDifficulty(_ difficulty: Difficulty) -> [ShapeKind] {
        switch difficulty {
        case .easy: return [.circle, .square, .triangle, .star]
        case .medium: return [.circle, .square, .triangle, .star, .heart, .diamond]
        case .hard: return allCases
        }
    }
}

struct ShapesProblem {
    let shape: ShapeKind
    let options: [String]  // display names
    let correctAnswer: String
}

@Observable
final class ShapesViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var currentRound = 0
    var totalRounds = 10
    var correctCount = 0
    var currentProblem: ShapesProblem?
    var selectedAnswer: String? = nil
    var isCorrect: Bool? = nil

    private var gameStartTime = Date()

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        currentRound = 0
        correctCount = 0
        selectedAnswer = nil
        isCorrect = nil
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
        nextProblem()
    }

    func nextProblem() {
        currentRound += 1
        selectedAnswer = nil
        isCorrect = nil

        let shapes = ShapeKind.forDifficulty(difficulty)
        let correctShape = shapes.randomElement()!
        let correct = correctShape.displayName

        var wrongAnswers = Set<String>()
        let others = shapes.filter { $0 != correctShape }
        for s in others.shuffled().prefix(3) {
            wrongAnswers.insert(s.displayName)
        }
        // If not enough, add from all shapes
        while wrongAnswers.count < 3 {
            let s = ShapeKind.allCases.randomElement()!
            if s.displayName != correct { wrongAnswers.insert(s.displayName) }
        }

        let options = (Array(wrongAnswers.prefix(3)) + [correct]).shuffled()
        currentProblem = ShapesProblem(shape: correctShape, options: options, correctAnswer: correct)
    }

    func selectAnswer(_ answer: String) {
        guard selectedAnswer == nil, let problem = currentProblem else { return }
        selectedAnswer = answer
        isCorrect = answer == problem.correctAnswer
        if isCorrect == true { correctCount += 1 }
        gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0)

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            guard self.selectedAnswer != nil else { return }
            if self.currentRound >= self.totalRounds { self.handleCompletion() }
            else { self.nextProblem() }
        }
    }

    private func handleCompletion() {
        let timeElapsed = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let pct = (correctCount * 100) / totalRounds
        let stars = pct >= 90 ? 3 : (pct >= 70 ? 2 : (pct >= 50 ? 1 : 0))
        gameState = .completed(won: pct >= 50, score: correctCount * 10, stars: stars, moves: totalRounds, timeElapsedMs: timeElapsed)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0) }
}
