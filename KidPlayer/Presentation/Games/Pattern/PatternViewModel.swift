import Foundation
import SwiftUI

enum PatternElement: Equatable, Hashable {
    case shape(String, Color)  // SF Symbol name + color

    var symbol: String {
        switch self { case .shape(let s, _): return s }
    }
    var color: Color {
        switch self { case .shape(_, let c): return c }
    }

    static let pool: [PatternElement] = [
        .shape("circle.fill", .red), .shape("square.fill", .blue),
        .shape("triangle.fill", .green), .shape("star.fill", .orange),
        .shape("heart.fill", .pink), .shape("diamond.fill", .purple),
        .shape("moon.fill", .indigo), .shape("sun.max.fill", .yellow),
    ]
}

struct PatternProblem {
    let sequence: [PatternElement]  // full pattern including answer
    let visibleCount: Int           // how many to show (last one hidden)
    let options: [PatternElement]
    let correctAnswer: PatternElement
}

@Observable
final class PatternViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var currentRound = 0
    var totalRounds = 8
    var correctCount = 0
    var currentProblem: PatternProblem?
    var selectedAnswer: PatternElement? = nil
    var isCorrect: Bool? = nil

    private var gameStartTime = Date()

    private var patternLength: Int {
        switch difficulty {
        case .easy: 4     // AB AB pattern, show 3, guess 4th
        case .medium: 6   // ABC ABC pattern
        case .hard: 8     // ABCD ABCD pattern
        }
    }

    private var repeatUnit: Int {
        switch difficulty {
        case .easy: 2
        case .medium: 3
        case .hard: 4
        }
    }

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        currentRound = 0; correctCount = 0; selectedAnswer = nil; isCorrect = nil
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
        nextProblem()
    }

    func nextProblem() {
        currentRound += 1; selectedAnswer = nil; isCorrect = nil

        let elements = Array(PatternElement.pool.shuffled().prefix(repeatUnit))
        var sequence: [PatternElement] = []
        for i in 0..<patternLength {
            sequence.append(elements[i % repeatUnit])
        }

        let correct = sequence.last!
        let visibleCount = sequence.count - 1

        var options = Set<PatternElement>()
        options.insert(correct)
        for el in PatternElement.pool.shuffled() {
            if options.count >= 4 { break }
            options.insert(el)
        }

        currentProblem = PatternProblem(
            sequence: sequence, visibleCount: visibleCount,
            options: Array(options).shuffled(), correctAnswer: correct
        )
    }

    func selectAnswer(_ answer: PatternElement) {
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
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let pct = (correctCount * 100) / totalRounds
        let stars = pct >= 90 ? 3 : (pct >= 70 ? 2 : (pct >= 50 ? 1 : 0))
        gameState = .completed(won: pct >= 50, score: correctCount * 10, stars: stars, moves: totalRounds, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0) }
}
