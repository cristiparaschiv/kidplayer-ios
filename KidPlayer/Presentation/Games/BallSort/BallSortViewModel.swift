import Foundation
import SwiftUI

@Observable
final class BallSortViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var tubes: [[Color]] = []
    var selectedTube: Int? = nil
    var moves = 0
    var tubeCapacity = 4

    private var gameStartTime = Date()

    private static let ballColors: [Color] = [
        .red, .blue, .green, .orange, .purple, .cyan, .pink, .yellow
    ]

    private var colorCount: Int {
        switch difficulty {
        case .easy: 3
        case .medium: 4
        case .hard: 5
        }
    }

    private var tubeCount: Int { colorCount + 1 } // one extra empty tube

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }

        let colors = Array(Self.ballColors.prefix(colorCount))

        // Create balls: 4 of each color
        var allBalls: [Color] = []
        for color in colors {
            allBalls.append(contentsOf: Array(repeating: color, count: tubeCapacity))
        }
        allBalls.shuffle()

        // Distribute into tubes
        tubes = []
        for i in 0..<colorCount {
            let start = i * tubeCapacity
            let end = start + tubeCapacity
            tubes.append(Array(allBalls[start..<end]))
        }
        // Add empty tube
        tubes.append([])

        selectedTube = nil
        moves = 0
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    func tapTube(_ index: Int) {
        guard gameState.isPlaying else { return }
        guard index < tubes.count else { return }

        if let selected = selectedTube {
            if selected == index {
                // Deselect
                selectedTube = nil
            } else {
                // Try to move ball
                tryMove(from: selected, to: index)
                selectedTube = nil
            }
        } else {
            // Select tube (only if it has balls)
            if !tubes[index].isEmpty {
                selectedTube = index
            }
        }
    }

    private func tryMove(from: Int, to: Int) {
        guard !tubes[from].isEmpty else { return }
        guard tubes[to].count < tubeCapacity else { return }

        let ball = tubes[from].last!

        // Can only place on same color or empty tube
        if tubes[to].isEmpty || tubes[to].last == ball {
            tubes[from].removeLast()
            tubes[to].append(ball)
            moves += 1
            gameState = .playing(score: 0, moves: moves, timeElapsedMs: 0)

            if isSolved() { handleCompletion() }
        }
    }

    private func isSolved() -> Bool {
        for tube in tubes {
            if tube.isEmpty { continue }
            if tube.count != tubeCapacity { return false }
            if Set(tube.map { "\($0)" }).count != 1 { return false }
        }
        return true
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let optimal = colorCount * tubeCapacity
        let stars: Int
        if moves <= optimal * 2 { stars = 3 }
        else if moves <= optimal * 4 { stars = 2 }
        else { stars = 1 }
        gameState = .completed(won: true, score: max(10, 100 - moves), stars: stars, moves: moves, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: 0, moves: moves, timeElapsedMs: 0) }
}
