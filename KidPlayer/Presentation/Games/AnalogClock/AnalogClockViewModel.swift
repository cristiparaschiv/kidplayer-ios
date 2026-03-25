import Foundation

struct ClockProblem {
    let hour: Int         // 1-12
    let minute: Int       // 0, 15, 30, 45
    let options: [String] // "3:00", "3:15", etc.
    let correctAnswer: String
}

@Observable
final class AnalogClockViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var currentRound = 0
    var totalRounds = 8
    var correctCount = 0
    var currentProblem: ClockProblem?
    var selectedAnswer: String? = nil
    var isCorrect: Bool? = nil

    private var gameStartTime = Date()

    private var minuteOptions: [Int] {
        switch difficulty {
        case .easy: [0]           // hours only (3:00)
        case .medium: [0, 30]     // half hours (3:30)
        case .hard: [0, 15, 30, 45] // quarter hours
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

        let hour = Int.random(in: 1...12)
        let minute = minuteOptions.randomElement()!
        let correct = formatTime(hour, minute)

        var wrongSet = Set<String>()
        while wrongSet.count < 3 {
            let wHour = Int.random(in: 1...12)
            let wMinute = minuteOptions.randomElement()!
            let wrong = formatTime(wHour, wMinute)
            if wrong != correct { wrongSet.insert(wrong) }
        }

        let options = (Array(wrongSet) + [correct]).shuffled()
        currentProblem = ClockProblem(hour: hour, minute: minute, options: options, correctAnswer: correct)
    }

    private func formatTime(_ hour: Int, _ minute: Int) -> String {
        "\(hour):\(String(format: "%02d", minute))"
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
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let pct = (correctCount * 100) / totalRounds
        let stars = pct >= 90 ? 3 : (pct >= 70 ? 2 : (pct >= 50 ? 1 : 0))
        gameState = .completed(won: pct >= 50, score: correctCount * 10, stars: stars, moves: totalRounds, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0) }
}
