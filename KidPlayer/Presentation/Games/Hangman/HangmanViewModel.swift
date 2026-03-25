import Foundation

struct HangmanWord {
    let word: String
    let category: String
}

@Observable
final class HangmanViewModel {
    var gameState: GameState = .ready
    var currentWord: HangmanWord?
    var guessedLetters: Set<Character> = []
    var wrongGuesses = 0
    var maxWrongGuesses = 6  // head, body, left arm, right arm, left leg, right leg
    var wins = 0
    var losses = 0
    var totalGames = 0

    private var gameStartTime = Date()

    private static let wordsByCategory: [(String, [String])] = [
        ("Animals", ["ELEPHANT", "GIRAFFE", "DOLPHIN", "PENGUIN", "RABBIT", "TURTLE", "MONKEY", "PARROT", "KITTEN", "PUPPY"]),
        ("Colors", ["PURPLE", "ORANGE", "YELLOW", "GREEN", "SILVER", "GOLDEN", "VIOLET", "INDIGO"]),
        ("Food", ["BANANA", "COOKIE", "CHEESE", "PIZZA", "MUFFIN", "CHERRY", "MELON", "PRETZEL"]),
        ("Nature", ["FLOWER", "FOREST", "GARDEN", "MEADOW", "RIVER", "ISLAND", "SUNSET", "RAINBOW"]),
        ("Animals", ["HAMSTER", "OCTOPUS", "CHEETAH", "PEACOCK", "PANDA", "FALCON", "BEAVER", "DONKEY"]),
    ]

    var revealedWord: String {
        guard let word = currentWord else { return "" }
        return word.word.map { char in
            guessedLetters.contains(char) ? String(char) : "_"
        }.joined(separator: " ")
    }

    var isWordComplete: Bool {
        guard let word = currentWord else { return false }
        return word.word.allSatisfy { guessedLetters.contains($0) }
    }

    var isGameOver: Bool {
        wrongGuesses >= maxWrongGuesses
    }

    func startNewGame() {
        let (category, words) = Self.wordsByCategory.randomElement()!
        let word = words.randomElement()!
        currentWord = HangmanWord(word: word, category: category)
        guessedLetters = []
        wrongGuesses = 0
        gameStartTime = Date()
        totalGames += 1
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    func guessLetter(_ letter: Character) {
        guard gameState.isPlaying else { return }
        guard !guessedLetters.contains(letter) else { return }

        guessedLetters.insert(letter)

        if let word = currentWord, !word.word.contains(letter) {
            wrongGuesses += 1
        }

        if isWordComplete {
            wins += 1
            let remainingLives = maxWrongGuesses - wrongGuesses
            let stars = remainingLives >= 5 ? 3 : (remainingLives >= 3 ? 2 : 1)
            let score = remainingLives * 20 + 40
            let timeElapsed = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
            gameState = .completed(won: true, score: score, stars: stars, moves: guessedLetters.count, timeElapsedMs: timeElapsed)
        } else if isGameOver {
            losses += 1
            let timeElapsed = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
            gameState = .completed(won: false, score: 0, stars: 0, moves: guessedLetters.count, timeElapsedMs: timeElapsed)
        }
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: 0, moves: guessedLetters.count, timeElapsedMs: 0) }
}
