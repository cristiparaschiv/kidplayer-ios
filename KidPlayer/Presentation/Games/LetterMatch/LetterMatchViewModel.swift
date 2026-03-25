import Foundation

struct LetterCard: Identifiable, Equatable {
    let id: Int
    let letter: String       // "A" or "a"
    let matchGroup: String   // "A" - uppercase for matching
    var isFaceUp: Bool = false
    var isMatched: Bool = false
}

@Observable
final class LetterMatchViewModel {
    var cards: [LetterCard] = []
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var firstFlippedIndex: Int? = nil
    var secondFlippedIndex: Int? = nil
    var matchedPairs = 0
    var moves = 0

    private var gameStartTime = Date()
    private var flipBackTask: Task<Void, Never>?

    var totalPairs: Int { cards.count / 2 }

    var gridColumns: Int {
        switch difficulty {
        case .easy: 4     // 8 cards (4 pairs) in 4x2
        case .medium: 4   // 12 cards (6 pairs) in 4x3
        case .hard: 4     // 16 cards (8 pairs) in 4x4
        }
    }

    private static let allLetters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        flipBackTask?.cancel()

        let pairCount: Int
        switch self.difficulty {
        case .easy: pairCount = 4
        case .medium: pairCount = 6
        case .hard: pairCount = 8
        }

        let letters = Array(Self.allLetters.shuffled().prefix(pairCount))
        cards = letters.enumerated().flatMap { index, letter in
            [
                LetterCard(id: index * 2, letter: String(letter), matchGroup: String(letter)),
                LetterCard(id: index * 2 + 1, letter: String(letter).lowercased(), matchGroup: String(letter))
            ]
        }.shuffled()

        firstFlippedIndex = nil
        secondFlippedIndex = nil
        matchedPairs = 0
        moves = 0
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    func onCardTap(_ index: Int) {
        guard gameState.isPlaying else { return }
        guard index < cards.count else { return }
        guard !cards[index].isFaceUp && !cards[index].isMatched else { return }
        guard firstFlippedIndex == nil || secondFlippedIndex == nil else { return }

        cards[index].isFaceUp = true

        if firstFlippedIndex == nil {
            firstFlippedIndex = index
        } else {
            secondFlippedIndex = index
            moves += 1
            gameState = .playing(score: matchedPairs * 100, moves: moves, timeElapsedMs: 0)

            let firstCard = cards[firstFlippedIndex!]

            if firstCard.matchGroup == cards[index].matchGroup && firstCard.letter != cards[index].letter {
                // Match! (must be different case)
                flipBackTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(500))
                    guard !Task.isCancelled else { return }
                    self.handleMatch(self.firstFlippedIndex!, index)
                }
            } else {
                // Mismatch
                flipBackTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(1200))
                    guard !Task.isCancelled else { return }
                    self.flipBack(self.firstFlippedIndex!, index)
                }
            }
        }
    }

    private func handleMatch(_ first: Int, _ second: Int) {
        cards[first].isMatched = true
        cards[second].isMatched = true
        firstFlippedIndex = nil
        secondFlippedIndex = nil
        matchedPairs += 1
        if matchedPairs == totalPairs { handleCompletion() }
    }

    private func flipBack(_ first: Int, _ second: Int) {
        cards[first].isFaceUp = false
        cards[second].isFaceUp = false
        firstFlippedIndex = nil
        secondFlippedIndex = nil
    }

    private func handleCompletion() {
        let timeElapsed = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let stars: Int
        if moves <= totalPairs { stars = 3 }
        else if moves <= Int(Double(totalPairs) * 1.5) { stars = 2 }
        else { stars = 1 }

        let baseScore = totalPairs * 100
        let efficiency = Int((Double(totalPairs) / Double(max(1, moves))) * 200)
        let timeBonus = max(0, 500 - Int(timeElapsed / 1000))
        gameState = .completed(won: true, score: baseScore + efficiency + timeBonus, stars: stars, moves: moves, timeElapsedMs: timeElapsed)
    }

    func pause() { flipBackTask?.cancel(); gameState = .paused }
    func resume() { gameState = .playing(score: matchedPairs * 100, moves: moves, timeElapsedMs: 0) }
    deinit { flipBackTask?.cancel() }
}
