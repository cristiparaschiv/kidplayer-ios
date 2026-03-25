import Foundation
import SwiftUI

struct PuzzleShape: Identifiable, Equatable {
    let id: Int
    let kind: ShapePuzzleKind
    let color: Color
    var isPlaced: Bool = false
}

enum ShapePuzzleKind: String, CaseIterable {
    case circle, square, triangle, star, heart, diamond, pentagon, hexagon

    var sfSymbol: String {
        switch self {
        case .circle: "circle.fill"
        case .square: "square.fill"
        case .triangle: "triangle.fill"
        case .star: "star.fill"
        case .heart: "heart.fill"
        case .diamond: "diamond.fill"
        case .pentagon: "pentagon.fill"
        case .hexagon: "hexagon.fill"
        }
    }
}

@Observable
final class ShapePuzzleViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var shapes: [PuzzleShape] = []
    var selectedShapeId: Int? = nil
    var placedCount = 0
    var moves = 0

    private var gameStartTime = Date()

    var totalShapes: Int { shapes.count }

    private var shapeCount: Int {
        switch difficulty {
        case .easy: 4
        case .medium: 6
        case .hard: 8
        }
    }

    private static let colors: [Color] = [
        .red, .blue, .green, .orange, .purple, .pink, .cyan, .indigo
    ]

    func startNewGame(difficulty: Difficulty? = nil) {
        if let difficulty { self.difficulty = difficulty }
        let count = shapeCount
        let kinds = Array(ShapePuzzleKind.allCases.shuffled().prefix(count))

        shapes = kinds.enumerated().map { i, kind in
            PuzzleShape(id: i, kind: kind, color: Self.colors[i % Self.colors.count])
        }

        selectedShapeId = nil
        placedCount = 0
        moves = 0
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    func selectShape(_ id: Int) {
        guard gameState.isPlaying else { return }
        guard let shape = shapes.first(where: { $0.id == id }), !shape.isPlaced else { return }
        selectedShapeId = id
    }

    func tapTarget(_ id: Int) {
        guard gameState.isPlaying else { return }
        guard let selectedId = selectedShapeId else { return }
        moves += 1

        if selectedId == id {
            // Correct placement
            if let idx = shapes.firstIndex(where: { $0.id == id }) {
                shapes[idx].isPlaced = true
                placedCount += 1
            }
            selectedShapeId = nil
            gameState = .playing(score: placedCount * 10, moves: moves, timeElapsedMs: 0)

            if placedCount == totalShapes {
                handleCompletion()
            }
        } else {
            // Wrong target - deselect
            selectedShapeId = nil
        }
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let stars: Int
        if moves <= totalShapes { stars = 3 }
        else if moves <= totalShapes * 2 { stars = 2 }
        else { stars = 1 }
        gameState = .completed(won: true, score: totalShapes * 10, stars: stars, moves: moves, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: placedCount * 10, moves: moves, timeElapsedMs: 0) }
}
