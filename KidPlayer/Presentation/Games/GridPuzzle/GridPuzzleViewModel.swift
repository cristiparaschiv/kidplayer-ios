import Foundation
import SwiftUI
import UIKit

struct GridPiece: Identifiable, Equatable {
    let id: Int           // original position
    let image: UIImage
    var currentPos: Int   // current position
}

@Observable
final class GridPuzzleViewModel {
    var gameState: GameState = .ready
    var difficulty: Difficulty = .easy
    var pieces: [GridPiece] = []
    var selectedPieceIndex: Int? = nil
    var moves = 0
    var gridSize = 3
    var previewImage: UIImage?

    private var gameStartTime = Date()

    func selectImage(_ imageName: String, difficulty: Difficulty) {
        self.difficulty = difficulty
        gridSize = difficulty == .easy ? 3 : (difficulty == .medium ? 4 : 5)

        guard let source = UIImage(named: imageName) else { return }
        previewImage = source

        let cgImage = source.cgImage!
        let tileW = cgImage.width / gridSize
        let tileH = cgImage.height / gridSize

        var newPieces: [GridPiece] = []
        for row in 0..<gridSize {
            for col in 0..<gridSize {
                let rect = CGRect(x: col * tileW, y: row * tileH, width: tileW, height: tileH)
                if let cropped = cgImage.cropping(to: rect) {
                    let id = row * gridSize + col
                    newPieces.append(GridPiece(id: id, image: UIImage(cgImage: cropped), currentPos: id))
                }
            }
        }

        // Shuffle positions
        var positions = Array(0..<(gridSize * gridSize))
        positions.shuffle()
        for i in 0..<newPieces.count {
            newPieces[i].currentPos = positions[i]
        }

        pieces = newPieces
        selectedPieceIndex = nil
        moves = 0
        gameStartTime = Date()
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    func tapPiece(at position: Int) {
        guard gameState.isPlaying else { return }

        if let selectedIdx = selectedPieceIndex {
            // Swap the two pieces
            guard let tappedIdx = pieces.firstIndex(where: { $0.currentPos == position }) else { return }

            let tempPos = pieces[selectedIdx].currentPos
            pieces[selectedIdx].currentPos = pieces[tappedIdx].currentPos
            pieces[tappedIdx].currentPos = tempPos

            selectedPieceIndex = nil
            moves += 1
            gameState = .playing(score: 0, moves: moves, timeElapsedMs: 0)

            if isSolved() { handleCompletion() }
        } else {
            // Select this piece
            selectedPieceIndex = pieces.firstIndex(where: { $0.currentPos == position })
        }
    }

    private func isSolved() -> Bool {
        pieces.allSatisfy { $0.id == $0.currentPos }
    }

    private func handleCompletion() {
        let t = Int64(Date().timeIntervalSince(gameStartTime) * 1000)
        let optimal = gridSize * gridSize
        let stars: Int
        if moves <= optimal { stars = 3 }
        else if moves <= optimal * 2 { stars = 2 }
        else { stars = 1 }
        gameState = .completed(won: true, score: max(10, 100 - moves), stars: stars, moves: moves, timeElapsedMs: t)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: 0, moves: moves, timeElapsedMs: 0) }
}
