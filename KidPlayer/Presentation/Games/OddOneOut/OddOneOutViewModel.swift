import Foundation
import SwiftUI

struct OddOneOutProblem {
    let items: [(String, Bool)]  // (emoji, isOdd)
    let hint: String
}

@Observable
final class OddOneOutViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var currentRound = 0
    var totalRounds = 10
    var correctCount = 0
    var currentProblem: OddOneOutProblem?
    var selectedIndex: Int? = nil
    var isCorrect: Bool? = nil

    private var gameStartTime = Date()

    private static let problemSets: [[(emoji: String, category: String)]] = [
        [("🍎", "fruit"), ("🍊", "fruit"), ("🍋", "fruit"), ("🐶", "animal")],
        [("🐱", "animal"), ("🐶", "animal"), ("🐸", "animal"), ("🌸", "flower")],
        [("🚗", "vehicle"), ("🚌", "vehicle"), ("🚂", "vehicle"), ("🌳", "nature")],
        [("⭐", "shape"), ("⭐", "shape"), ("⭐", "shape"), ("🌙", "shape")],
        [("🔴", "red"), ("🔴", "red"), ("🔴", "red"), ("🔵", "blue")],
        [("🐟", "sea"), ("🐬", "sea"), ("🐙", "sea"), ("🐦", "bird")],
        [("🎸", "instrument"), ("🎹", "instrument"), ("🥁", "instrument"), ("⚽", "sport")],
        [("📕", "book"), ("📗", "book"), ("📘", "book"), ("✏️", "stationery")],
        [("🌞", "sky"), ("🌙", "sky"), ("⭐", "sky"), ("🌊", "water")],
        [("👟", "footwear"), ("👢", "footwear"), ("👠", "footwear"), ("🎩", "hat")],
        [("🍕", "food"), ("🍔", "food"), ("🌭", "food"), ("🎵", "music")],
        [("✈️", "fly"), ("🚀", "fly"), ("🦅", "fly"), ("🚢", "water")],
        [("🐻", "bear"), ("🧸", "bear"), ("🐻‍❄️", "bear"), ("🦁", "cat")],
        [("🎾", "ball"), ("⚽", "ball"), ("🏀", "ball"), ("🏓", "racket")],
        [("🌺", "flower"), ("🌻", "flower"), ("🌷", "flower"), ("🍄", "mushroom")],
    ]

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        currentRound = 0; correctCount = 0; selectedIndex = nil; isCorrect = nil
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
        nextProblem()
    }

    func nextProblem() {
        currentRound += 1; selectedIndex = nil; isCorrect = nil

        let set = Self.problemSets.randomElement()!
        let oddIndex = set.firstIndex(where: { item in
            let category = item.category
            return set.filter({ $0.category == category }).count == 1
        }) ?? 3

        let items = set.enumerated().map { (i, item) in
            (item.emoji, i == oddIndex)
        }.shuffled()

        currentProblem = OddOneOutProblem(items: items, hint: "Which one is different?")
    }

    func selectItem(_ index: Int) {
        guard selectedIndex == nil, let problem = currentProblem else { return }
        selectedIndex = index
        isCorrect = problem.items[index].1 // .1 is isOdd
        if isCorrect == true { correctCount += 1 }
        gameState = .playing(score: correctCount * 10, moves: currentRound, timeElapsedMs: 0)

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            guard self.selectedIndex != nil else { return }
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
