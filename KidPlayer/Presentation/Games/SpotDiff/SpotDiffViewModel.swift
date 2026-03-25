import Foundation
import SwiftUI

struct DiffRegion: Identifiable {
    let id: Int
    let position: CGPoint  // normalized 0-1
    let radius: CGFloat    // normalized
    var found: Bool = false
}

struct SpotDiffLevel {
    let leftEmojis: [(String, CGPoint)]   // emoji + normalized position
    let rightEmojis: [(String, CGPoint)]
    var differences: [DiffRegion]
}

@Observable
final class SpotDiffViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var currentLevel: SpotDiffLevel?
    var foundCount = 0
    var totalDiffs = 0
    var taps = 0
    var currentRound = 0
    var totalRounds = 3

    private var gameStartTime = Date()

    private var diffCount: Int {
        switch difficulty {
        case .easy: 3
        case .medium: 5
        case .hard: 7
        }
    }

    private static let emojiPool = ["🌳", "🏠", "☀️", "🌸", "🐦", "🦋", "🍎", "⭐", "🌈", "☁️", "🐱", "🐶", "🌻", "🎈", "🍄"]

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        currentRound = 0; foundCount = 0; taps = 0
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
        generateLevel()
    }

    private func generateLevel() {
        currentRound += 1
        let count = diffCount
        let itemCount = 12

        // Generate base scene
        var positions: [CGPoint] = []
        for _ in 0..<itemCount {
            var pos: CGPoint
            repeat {
                pos = CGPoint(x: CGFloat.random(in: 0.1...0.9), y: CGFloat.random(in: 0.1...0.9))
            } while positions.contains(where: { abs($0.x - pos.x) < 0.12 && abs($0.y - pos.y) < 0.12 })
            positions.append(pos)
        }

        let emojis = Self.emojiPool.shuffled().prefix(itemCount)
        let baseItems = zip(emojis, positions).map { ($0.0, $0.1) }

        // Create right side with differences
        var rightItems = baseItems
        var diffs: [DiffRegion] = []

        // Pick random items to change
        let diffIndices = Array(0..<itemCount).shuffled().prefix(min(count, itemCount))
        let replacementEmojis = Self.emojiPool.filter { !emojis.contains($0) }.shuffled()

        for (i, idx) in diffIndices.enumerated() {
            let pos = positions[idx]
            if i < replacementEmojis.count {
                rightItems[idx] = (replacementEmojis[i], pos)
            }
            diffs.append(DiffRegion(id: i, position: pos, radius: 0.08))
        }

        totalDiffs = diffs.count
        foundCount = 0
        currentLevel = SpotDiffLevel(leftEmojis: baseItems, rightEmojis: Array(rightItems), differences: diffs)
    }

    func tapAt(_ point: CGPoint, isRightSide: Bool) {
        guard gameState.isPlaying, var level = currentLevel else { return }
        taps += 1

        // Check if tap is near a difference (only valid on right side)
        if isRightSide {
            for i in 0..<level.differences.count {
                if !level.differences[i].found {
                    let diff = level.differences[i]
                    let dist = sqrt(pow(point.x - diff.position.x, 2) + pow(point.y - diff.position.y, 2))
                    if dist < diff.radius + 0.05 {
                        level.differences[i].found = true
                        currentLevel = level
                        foundCount += 1
                        gameState = .playing(score: foundCount * 10, moves: taps, timeElapsedMs: 0)

                        if foundCount >= totalDiffs {
                            if currentRound >= totalRounds { handleCompletion() }
                            else {
                                Task { @MainActor in
                                    try? await Task.sleep(for: .seconds(1.0))
                                    self.generateLevel()
                                }
                            }
                        }
                        return
                    }
                }
            }
        }
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let efficiency = Double(totalDiffs * totalRounds) / Double(max(1, taps))
        let stars: Int
        if efficiency > 0.7 { stars = 3 }
        else if efficiency > 0.4 { stars = 2 }
        else { stars = 1 }
        gameState = .completed(won: true, score: foundCount * 10, stars: stars, moves: taps, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: foundCount * 10, moves: taps, timeElapsedMs: 0) }
}
