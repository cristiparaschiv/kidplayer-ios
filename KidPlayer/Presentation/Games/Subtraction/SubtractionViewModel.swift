import Foundation

@Observable
final class SubtractionViewModel {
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

        // Ensure a >= b so result is never negative
        var a = Int.random(in: 1...maxNumber)
        var b = Int.random(in: 1...maxNumber)
        if b > a { swap(&a, &b) }
        let correct = a - b

        var wrongAnswers = Set<Int>()
        var attempts = 0
        while wrongAnswers.count < 3 && attempts < 50 {
            attempts += 1
            let offset = Int.random(in: 1...max(3, correct + 2))
            let wrong = Bool.random() ? correct + offset : max(0, correct - offset)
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
        guard selectedAnswer == nil, let problem = currentProblem else { return }

        selectedAnswer = answer
        isCorrect = answer == problem.correctAnswer
        if isCorrect == true { correctCount += 1 }
        gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0)

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            guard self.selectedAnswer != nil else { return }
            if self.currentRound >= self.totalRounds {
                self.handleCompletion()
            } else {
                self.nextProblem()
            }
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
