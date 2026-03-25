import Foundation

struct SpellingWord {
    let word: String
    let emoji: String
    let scrambledLetters: [Character]
}

@Observable
final class SpellingViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var currentRound = 0
    var totalRounds = 8
    var correctCount = 0
    var currentWord: SpellingWord?
    var enteredLetters: [Character] = []
    var availableLetters: [Character] = []
    var wrongShake = false

    private var gameStartTime = Date()

    private static let easyWords: [(String, String)] = [
        ("cat", "🐱"), ("dog", "🐶"), ("sun", "☀️"), ("hat", "🎩"),
        ("bus", "🚌"), ("cup", "☕"), ("bed", "🛏️"), ("pen", "🖊️"),
        ("box", "📦"), ("egg", "🥚"), ("ant", "🐜"), ("bat", "🦇"),
    ]

    private static let mediumWords: [(String, String)] = [
        ("fish", "🐟"), ("bird", "🐦"), ("tree", "🌳"), ("star", "⭐"),
        ("cake", "🎂"), ("book", "📖"), ("frog", "🐸"), ("duck", "🦆"),
        ("lion", "🦁"), ("bear", "🐻"), ("moon", "🌙"), ("rain", "🌧️"),
    ]

    private static let hardWords: [(String, String)] = [
        ("apple", "🍎"), ("house", "🏠"), ("plane", "✈️"), ("train", "🚂"),
        ("water", "💧"), ("horse", "🐴"), ("mouse", "🐭"), ("cloud", "☁️"),
        ("snail", "🐌"), ("beach", "🏖️"), ("grape", "🍇"), ("lemon", "🍋"),
    ]

    private var wordList: [(String, String)] {
        switch difficulty {
        case .easy: Self.easyWords
        case .medium: Self.mediumWords
        case .hard: Self.hardWords
        }
    }

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        currentRound = 0
        correctCount = 0
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
        nextWord()
    }

    func nextWord() {
        currentRound += 1
        enteredLetters = []
        wrongShake = false

        let (word, emoji) = wordList.randomElement()!
        let scrambled = Array(word.uppercased()).shuffled()
        currentWord = SpellingWord(word: word.uppercased(), emoji: emoji, scrambledLetters: scrambled)
        availableLetters = scrambled
    }

    func tapLetter(at index: Int) {
        guard let word = currentWord else { return }
        let letter = availableLetters[index]
        let expectedIndex = enteredLetters.count
        let expectedLetter = Array(word.word)[expectedIndex]

        if letter == expectedLetter {
            enteredLetters.append(letter)
            availableLetters[index] = " " // Mark as used

            // Check completion
            if enteredLetters.count == word.word.count {
                correctCount += 1
                gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0)

                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.0))
                    if self.currentRound >= self.totalRounds {
                        self.handleCompletion()
                    } else {
                        self.nextWord()
                    }
                }
            }
        } else {
            // Wrong letter - shake
            wrongShake = true
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                self.wrongShake = false
            }
        }
    }

    func removeLast() {
        guard let word = currentWord, !enteredLetters.isEmpty else { return }
        let removed = enteredLetters.removeLast()
        // Find the first empty slot that originally had this letter and restore it
        if let original = word.scrambledLetters.enumerated().first(where: { availableLetters[$0.offset] == " " && $0.element == removed }) {
            availableLetters[original.offset] = removed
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
