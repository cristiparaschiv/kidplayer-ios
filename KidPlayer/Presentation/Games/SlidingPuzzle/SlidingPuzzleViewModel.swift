import Foundation
import SwiftUI
import UIKit

struct PuzzleTile: Identifiable, Equatable {
    let id: Int           // original position (0-based)
    let image: UIImage?   // nil = empty tile
    var currentPos: Int   // current position in grid
}

@Observable
final class SlidingPuzzleViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var tiles: [PuzzleTile] = []
    var moves = 0
    var gridSize = 3
    var selectedImageName: String?
    var previewImage: UIImage?
    var showPreview = false

    private var gameStartTime = Date()

    static let puzzleImages: [(String, String, String)] = [
        ("Animals", "puzzle_animals1", "Animals 1"),
        ("Animals", "puzzle_animals2", "Animals 2"),
        ("Animals", "puzzle_animals3", "Animals 3"),
        ("Cars", "puzzle_cars1", "Cars 1"),
        ("Cars", "puzzle_cars2", "Cars 2"),
        ("Space", "puzzle_space1", "Space 1"),
    ]

    var emptyIndex: Int {
        tiles.firstIndex(where: { $0.image == nil })?.let { tiles[$0].currentPos } ?? (gridSize * gridSize - 1)
    }

    func selectImage(_ imageName: String, difficulty: Difficulty) {
        self.difficulty = difficulty
        self.selectedImageName = imageName
        gridSize = difficulty == .easy ? 3 : (difficulty == .medium ? 4 : 5)

        guard let source = UIImage(named: imageName) else { return }
        previewImage = source
        let slices = sliceImage(source, into: gridSize)

        // Create tiles (last one is empty)
        var newTiles: [PuzzleTile] = []
        for i in 0..<(gridSize * gridSize - 1) {
            newTiles.append(PuzzleTile(id: i, image: slices[i], currentPos: i))
        }
        newTiles.append(PuzzleTile(id: gridSize * gridSize - 1, image: nil, currentPos: gridSize * gridSize - 1))

        // Shuffle ensuring solvability
        tiles = shuffleSolvable(newTiles)
        moves = 0
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    func tapTile(at position: Int) {
        guard gameState.isPlaying else { return }

        let emptyPos = tiles.first(where: { $0.image == nil })?.currentPos ?? -1
        guard isAdjacent(position, emptyPos) else { return }

        // Swap
        guard let tileIdx = tiles.firstIndex(where: { $0.currentPos == position }),
              let emptyIdx = tiles.firstIndex(where: { $0.image == nil }) else { return }

        tiles[tileIdx].currentPos = emptyPos
        tiles[emptyIdx].currentPos = position
        moves += 1
        gameState = .playing(score: 0, moves: moves, timeElapsedMs: 0)

        if isSolved() {
            handleCompletion()
        }
    }

    func togglePreview() { showPreview.toggle() }

    private func isSolved() -> Bool {
        tiles.allSatisfy { $0.id == $0.currentPos }
    }

    private func isAdjacent(_ a: Int, _ b: Int) -> Bool {
        let rowA = a / gridSize, colA = a % gridSize
        let rowB = b / gridSize, colB = b % gridSize
        return abs(rowA - rowB) + abs(colA - colB) == 1
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let optimal = gridSize * gridSize * 3 // rough optimal move count
        let stars: Int
        if moves <= optimal { stars = 3 }
        else if moves <= optimal * 2 { stars = 2 }
        else { stars = 1 }
        gameState = .completed(won: true, score: max(10, 100 - moves), stars: stars, moves: moves, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: 0, moves: moves, timeElapsedMs: 0) }

    // MARK: - Image Slicing

    private func sliceImage(_ image: UIImage, into size: Int) -> [UIImage] {
        let cgImage = image.cgImage!
        let tileW = cgImage.width / size
        let tileH = cgImage.height / size
        var slices: [UIImage] = []

        for row in 0..<size {
            for col in 0..<size {
                let rect = CGRect(x: col * tileW, y: row * tileH, width: tileW, height: tileH)
                if let cropped = cgImage.cropping(to: rect) {
                    slices.append(UIImage(cgImage: cropped))
                }
            }
        }
        return slices
    }

    // MARK: - Solvable Shuffle

    private func shuffleSolvable(_ original: [PuzzleTile]) -> [PuzzleTile] {
        var tiles = original
        // Perform random valid swaps from solved state
        let totalSwaps = gridSize * gridSize * 20
        for _ in 0..<totalSwaps {
            let emptyPos = tiles.first(where: { $0.image == nil })?.currentPos ?? 0
            let row = emptyPos / gridSize, col = emptyPos % gridSize
            var neighbors: [Int] = []
            if row > 0 { neighbors.append((row - 1) * gridSize + col) }
            if row < gridSize - 1 { neighbors.append((row + 1) * gridSize + col) }
            if col > 0 { neighbors.append(row * gridSize + (col - 1)) }
            if col < gridSize - 1 { neighbors.append(row * gridSize + (col + 1)) }

            if let neighbor = neighbors.randomElement(),
               let tileIdx = tiles.firstIndex(where: { $0.currentPos == neighbor }),
               let emptyIdx = tiles.firstIndex(where: { $0.image == nil }) {
                tiles[tileIdx].currentPos = emptyPos
                tiles[emptyIdx].currentPos = neighbor
            }
        }
        return tiles
    }
}

// Helper extension
private extension Optional {
    var `let`: ((Wrapped) -> Wrapped)? { nil } // placeholder, not actually used
}

extension Int {
    fileprivate func `let`(_ transform: (Int) -> Int) -> Int { transform(self) }
}
