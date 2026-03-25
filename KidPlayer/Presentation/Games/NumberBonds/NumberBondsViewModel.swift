import Foundation

struct BondProblem {
    let total: Int
    let partA: Int
    let partB: Int
    let missingPart: Int  // 0 = partA missing, 1 = partB missing, 2 = total missing
    let options: [Int]
    let correctAnswer: Int
}

@Observable
final class NumberBondsViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var currentRound = 0
    var totalRounds = 10
    var correctCount = 0
    var currentProblem: BondProblem?
    var selectedAnswer: Int? = nil
    var isCorrect: Bool? = nil

    private var gameStartTime = Date()

    private var maxTotal: Int {
        switch difficulty {
        case .easy: 5
        case .medium: 10
        case .hard: 20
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

        let total = Int.random(in: 2...maxTotal)
        let partA = Int.random(in: 1..<total)
        let partB = total - partA
        let missingPart = Int.random(in: 0...2)

        let correct: Int
        switch missingPart {
        case 0: correct = partA
        case 1: correct = partB
        default: correct = total
        }

        var wrongSet = Set<Int>()
        var attempts = 0
        while wrongSet.count < 3 && attempts < 50 {
            attempts += 1
            let offset = Int.random(in: 1...max(3, correct + 2))
            let wrong = Bool.random() ? correct + offset : max(0, correct - offset)
            if wrong != correct && wrong >= 0 { wrongSet.insert(wrong) }
        }
        var fallback = correct + 1
        while wrongSet.count < 3 { if fallback != correct { wrongSet.insert(fallback) }; fallback += 1 }

        let options = (Array(wrongSet.prefix(3)) + [correct]).shuffled()
        currentProblem = BondProblem(total: total, partA: partA, partB: partB, missingPart: missingPart, options: options, correctAnswer: correct)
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
