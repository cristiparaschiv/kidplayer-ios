import Foundation
import SwiftUI

/// Card symbols with emoji and color
enum CardSymbol: String, CaseIterable {
    case star, heart, circle, square, triangle, diamond
    case moon, sun, flower, butterfly, fish, bird

    var emoji: String {
        switch self {
        case .star: "⭐"
        case .heart: "❤️"
        case .circle: "🔵"
        case .square: "🟩"
        case .triangle: "🔺"
        case .diamond: "💎"
        case .moon: "🌙"
        case .sun: "☀️"
        case .flower: "🌸"
        case .butterfly: "🦋"
        case .fish: "🐟"
        case .bird: "🐦"
        }
    }

    var color: Color {
        switch self {
        case .star: Color(hex: "FFD700")
        case .heart: Color(hex: "E91E63")
        case .circle: Color(hex: "2196F3")
        case .square: Color(hex: "4CAF50")
        case .triangle: Color(hex: "FF9800")
        case .diamond: Color(hex: "9C27B0")
        case .moon: Color(hex: "3F51B5")
        case .sun: Color(hex: "FFC107")
        case .flower: Color(hex: "E91E63")
        case .butterfly: Color(hex: "00BCD4")
        case .fish: Color(hex: "03A9F4")
        case .bird: Color(hex: "8BC34A")
        }
    }
}

/// State for a single memory card
struct MemoryCard: Identifiable, Equatable {
    let id: Int
    let symbol: CardSymbol
    var isFaceUp: Bool = false
    var isMatched: Bool = false
}

@Observable
final class MemoryGameViewModel {
    var cards: [MemoryCard] = []
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var firstFlippedIndex: Int? = nil
    var secondFlippedIndex: Int? = nil
    var matchedPairs: Int = 0
    var moves: Int = 0

    private var gameStartTime: Date = Date()
    private var flipBackTask: Task<Void, Never>?

    var totalPairs: Int { cards.count / 2 }

    var gridColumns: Int {
        switch difficulty {
        case .easy: 3     // 6 cards in 3x2
        case .medium: 4   // 12 cards in 4x3
        case .hard: 4     // 16 cards in 4x4
        }
    }

    // MARK: - New Game

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        flipBackTask?.cancel()

        let pairCount: Int
        switch self.difficulty {
        case .easy: pairCount = 3
        case .medium: pairCount = 6
        case .hard: pairCount = 8
        }

        let symbols = Array(CardSymbol.allCases.shuffled().prefix(pairCount))

        cards = symbols.enumerated().flatMap { (index, symbol) in
            [
                MemoryCard(id: index * 2, symbol: symbol),
                MemoryCard(id: index * 2 + 1, symbol: symbol)
            ]
        }.shuffled()

        firstFlippedIndex = nil
        secondFlippedIndex = nil
        matchedPairs = 0
        moves = 0
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    // MARK: - Card Tap

    func onCardTap(_ index: Int) {
        guard gameState.isPlaying else { return }
        guard index < cards.count else { return }
        guard !cards[index].isFaceUp && !cards[index].isMatched else { return }
        guard firstFlippedIndex == nil || secondFlippedIndex == nil else { return }

        // Flip the card
        cards[index].isFaceUp = true

        if firstFlippedIndex == nil {
            // First card
            firstFlippedIndex = index
        } else {
            // Second card
            secondFlippedIndex = index
            moves += 1
            gameState = .playing(score: matchedPairs * 100, moves: moves, timeElapsedMs: 0)

            let firstIndex = firstFlippedIndex!
            let firstCard = cards[firstIndex]

            if firstCard.symbol == cards[index].symbol {
                // Match!
                flipBackTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(500))
                    guard !Task.isCancelled else { return }
                    self.handleMatch(firstIndex, index)
                }
            } else {
                // Mismatch
                flipBackTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(1200))
                    guard !Task.isCancelled else { return }
                    self.flipBack(firstIndex, index)
                }
            }
        }
    }

    // MARK: - Match / Mismatch

    private func handleMatch(_ first: Int, _ second: Int) {
        cards[first].isMatched = true
        cards[second].isMatched = true
        firstFlippedIndex = nil
        secondFlippedIndex = nil
        matchedPairs += 1

        if matchedPairs == totalPairs {
            handleCompletion()
        }
    }

    private func flipBack(_ first: Int, _ second: Int) {
        cards[first].isFaceUp = false
        cards[second].isFaceUp = false
        firstFlippedIndex = nil
        secondFlippedIndex = nil
    }

    private func handleCompletion() {
        let timeElapsed = Int64(Date().timeIntervalSince(gameStartTime) * 1000)

        // Stars based on efficiency (moves vs pairs)
        let stars: Int
        if moves <= totalPairs {
            stars = 3  // Perfect: one try per pair
        } else if moves <= Int(Double(totalPairs) * 1.5) {
            stars = 2
        } else {
            stars = 1
        }

        // Score: base + efficiency bonus + time bonus
        let baseScore = totalPairs * 100
        let efficiencyBonus = Int((Double(totalPairs) / Double(moves)) * 200)
        let timeBonus = max(0, 500 - Int(timeElapsed / 1000))
        let totalScore = baseScore + efficiencyBonus + timeBonus

        gameState = .completed(won: true, score: totalScore, stars: stars, moves: moves, timeElapsedMs: timeElapsed)
    }

    // MARK: - Pause / Resume

    func pause() {
        flipBackTask?.cancel()
        gameState = .paused
    }

    func resume() {
        gameState = .playing(score: matchedPairs * 100, moves: moves, timeElapsedMs: 0)
    }

    deinit {
        flipBackTask?.cancel()
    }
}
