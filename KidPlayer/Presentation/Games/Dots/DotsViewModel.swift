import Foundation
import SwiftUI

struct Dot: Identifiable {
    let id: Int          // 1-based number
    let position: CGPoint // normalized 0-1
    var isConnected: Bool = false
}

@Observable
final class DotsViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var dots: [Dot] = []
    var nextDotIndex = 0    // index into dots array
    var connectedLines: [(CGPoint, CGPoint)] = []
    var wrongTap = false
    var currentRound = 0
    var totalRounds = 5
    var correctCount = 0

    private var gameStartTime = Date()

    private var dotCount: Int {
        switch difficulty {
        case .easy: 8
        case .medium: 12
        case .hard: 16
        }
    }

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        currentRound = 0; correctCount = 0
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
        generateDots()
    }

    private func generateDots() {
        currentRound += 1
        nextDotIndex = 0
        connectedLines = []
        wrongTap = false

        // Generate dots in a rough path so they don't overlap
        let count = dotCount
        var positions: [CGPoint] = []

        // Create a winding path
        let margin: CGFloat = 0.1
        let range = 1.0 - margin * 2

        for i in 0..<count {
            var pos: CGPoint
            var attempts = 0
            repeat {
                pos = CGPoint(
                    x: margin + CGFloat.random(in: 0...range),
                    y: margin + CGFloat.random(in: 0...range)
                )
                attempts += 1
            } while attempts < 50 && positions.contains(where: { distance($0, pos) < 0.12 })
            positions.append(pos)
        }

        dots = positions.enumerated().map { i, pos in
            Dot(id: i + 1, position: pos)
        }
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2))
    }

    func tapDot(_ dotId: Int) {
        guard gameState.isPlaying else { return }
        let expectedId = dots[nextDotIndex].id

        if dotId == expectedId {
            dots[nextDotIndex].isConnected = true

            if nextDotIndex > 0 {
                let from = dots[nextDotIndex - 1].position
                let to = dots[nextDotIndex].position
                connectedLines.append((from, to))
            }

            nextDotIndex += 1

            if nextDotIndex >= dots.count {
                // Round complete
                correctCount += 1
                gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0)

                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.0))
                    if self.currentRound >= self.totalRounds {
                        self.handleCompletion()
                    } else {
                        self.generateDots()
                    }
                }
            }
        } else {
            wrongTap = true
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                self.wrongTap = false
            }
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
