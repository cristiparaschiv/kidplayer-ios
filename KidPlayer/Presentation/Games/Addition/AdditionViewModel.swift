import Foundation

struct MathProblem {
    let a: Int
    let b: Int
    let correctAnswer: Int
    let options: [Int]
}

@Observable
final class AdditionViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var currentRound = 0
    var totalRounds = 10
    var correctCount = 0
    var currentProblem: MathProblem?
    var selectedAnswer: Int? = nil
    var isCorrect: Bool? = nil

    private var gameStartTime = Date()

    private var maxNumber: Int {
        switch difficulty {
        case .easy: 5
        case .medium: 10
        case .hard: 20
        }
    }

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

        let a = Int.random(in: 1...maxNumber)
        let b = Int.random(in: 1...maxNumber)
        let correct = a + b

        // Generate 3 wrong answers that are plausible
        var wrongAnswers = Set<Int>()
        var attempts = 0
        while wrongAnswers.count < 3 && attempts < 50 {
            attempts += 1
            let offset = Int.random(in: 1...3)
            let wrong = Bool.random() ? correct + offset : max(1, correct - offset)
            if wrong != correct { wrongAnswers.insert(wrong) }
        }
        var fallback = correct + 1
        while wrongAnswers.count < 3 {
            if fallback != correct { wrongAnswers.insert(fallback) }
            fallback += 1
        }

        let options = (Array(wrongAnswers) + [correct]).shuffled()
        currentProblem = MathProblem(a: a, b: b, correctAnswer: correct, options: options)
    }

    func selectAnswer(_ answer: Int) {
        guard selectedAnswer == nil else { return }
        guard let problem = currentProblem else { return }

        selectedAnswer = answer
        isCorrect = answer == problem.correctAnswer

        if isCorrect == true {
            correctCount += 1
        }

        gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0)

        // Auto-advance after delay
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            guard self.selectedAnswer != nil else { return } // game may have been restarted

            if self.currentRound >= self.totalRounds {
                self.handleCompletion()
            } else {
                self.nextProblem()
            }
        }
    }

    private func handleCompletion() {
        let timeElapsed = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let scorePercent = (correctCount * 100) / totalRounds

        let stars: Int
        if scorePercent >= 90 { stars = 3 }
        else if scorePercent >= 70 { stars = 2 }
        else if scorePercent >= 50 { stars = 1 }
        else { stars = 0 }

        let score = correctCount * 10

        gameState = .completed(
            won: scorePercent >= 50,
            score: score,
            stars: stars,
            moves: totalRounds,
            timeElapsedMs: timeElapsed
        )
    }

    func pause() { gameState = .paused }

    func resume() {
        gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0)
    }
}
