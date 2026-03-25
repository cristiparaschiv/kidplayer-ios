import Foundation
import SwiftUI

struct ColorMixProblem {
    let color1: (Color, String)
    let color2: (Color, String)
    let resultColor: (Color, String)
    let options: [(Color, String)]
}

@Observable
final class ColorMixViewModel {
    var gameState: GameState = .ready
    var currentRound = 0
    var totalRounds = 8
    var correctCount = 0
    var currentProblem: ColorMixProblem?
    var selectedAnswer: String? = nil
    var isCorrect: Bool? = nil

    private var gameStartTime = Date()

    private static let mixes: [((Color, String), (Color, String), (Color, String))] = [
        ((.red, "Red"), (.blue, "Blue"), (.purple, "Purple")),
        ((.red, "Red"), (.yellow, "Yellow"), (.orange, "Orange")),
        ((.blue, "Blue"), (.yellow, "Yellow"), (.green, "Green")),
        ((.red, "Red"), (.white, "White"), (.pink, "Pink")),
        ((.blue, "Blue"), (.white, "White"), (Color(hex: "87CEEB"), "Light Blue")),
        ((.red, "Red"), (.green, "Green"), (Color(hex: "8B4513"), "Brown")),
        ((.yellow, "Yellow"), (.white, "White"), (Color(hex: "FFFACD"), "Cream")),
        ((.blue, "Blue"), (.red, "Red"), (.purple, "Purple")),
        ((.yellow, "Yellow"), (.red, "Red"), (.orange, "Orange")),
        ((.yellow, "Yellow"), (.blue, "Blue"), (.green, "Green")),
    ]

    private static let allResults: [(Color, String)] = [
        (.purple, "Purple"), (.orange, "Orange"), (.green, "Green"),
        (.pink, "Pink"), (Color(hex: "87CEEB"), "Light Blue"),
        (Color(hex: "8B4513"), "Brown"), (Color(hex: "FFFACD"), "Cream"),
        (.red, "Red"), (.blue, "Blue"), (.yellow, "Yellow"),
    ]

    func startNewGame() {
        currentRound = 0; correctCount = 0; selectedAnswer = nil; isCorrect = nil
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
        nextProblem()
    }

    func nextProblem() {
        currentRound += 1; selectedAnswer = nil; isCorrect = nil

        let mix = Self.mixes.randomElement()!
        let correct = mix.2

        var optionSet = Set<String>()
        optionSet.insert(correct.1)
        var options: [(Color, String)] = [correct]

        for result in Self.allResults.shuffled() {
            if optionSet.count >= 4 { break }
            if !optionSet.contains(result.1) {
                optionSet.insert(result.1)
                options.append(result)
            }
        }

        currentProblem = ColorMixProblem(
            color1: mix.0, color2: mix.1,
            resultColor: correct, options: options.shuffled()
        )
    }

    func selectAnswer(_ name: String) {
        guard selectedAnswer == nil, let problem = currentProblem else { return }
        selectedAnswer = name
        isCorrect = name == problem.resultColor.1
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
