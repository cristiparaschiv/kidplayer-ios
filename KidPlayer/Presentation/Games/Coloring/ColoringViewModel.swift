import Foundation
import SwiftUI
import UIKit

/// Manages coloring game with flood fill on bitmap
@Observable
final class ColoringViewModel {
    var gameState: GameState = .ready
    var selectedColor: Color = .red
    var selectedCategory: String?
    var selectedImageName: String?
    var coloredImage: UIImage?
    var originalImage: UIImage?
    var undoStack: [UIImage] = []
    var coloredRegions = 0
    var totalTaps = 0

    let maxUndoSteps = 20

    static let categories: [(String, [(String, String)])] = [
        ("Animals", [("coloring_animals1", "Animal 1"), ("coloring_animals2", "Animal 2")]),
        ("Cars", [("coloring_cars1", "Car 1"), ("coloring_cars2", "Car 2")]),
        ("Space", [("coloring_space1", "Space 1"), ("coloring_space2", "Space 2")]),
    ]

    static let palette: [(Color, String)] = [
        (.red, "Red"), (.orange, "Orange"), (.yellow, "Yellow"), (.green, "Green"),
        (.blue, "Blue"), (.purple, "Purple"), (.pink, "Pink"), (.brown, "Brown"),
        (.cyan, "Cyan"), (.mint, "Mint"), (.indigo, "Indigo"),
        (Color(hex: "FF6347"), "Tomato"), (Color(hex: "FFD700"), "Gold"),
        (Color(hex: "8B4513"), "Saddle"), (Color(hex: "FF69B4"), "Hot Pink"),
        (Color(hex: "00CED1"), "Turquoise"), (Color(hex: "7B68EE"), "Slate Blue"),
        (Color(hex: "32CD32"), "Lime"), (Color(hex: "FF4500"), "Orange Red"),
        (Color(hex: "DA70D6"), "Orchid"), (Color(hex: "6B8E23"), "Olive"),
        (Color(hex: "DC143C"), "Crimson"), (Color(hex: "00FA9A"), "Spring"),
        (Color(hex: "4169E1"), "Royal"), (.black, "Black"),
    ]

    func selectImage(_ imageName: String) {
        selectedImageName = imageName
        guard let img = UIImage(named: imageName) else { return }
        originalImage = img
        coloredImage = img.copy() as? UIImage
        undoStack = []
        coloredRegions = 0
        totalTaps = 0
        gameState = .playing(score: 0, moves: 0, timeElapsedMs: 0)
    }

    func tapAt(point: CGPoint, in size: CGSize) {
        guard let image = coloredImage else { return }
        guard gameState.isPlaying else { return }

        // Convert tap point to image coordinates
        let scaleX = image.size.width / size.width
        let scaleY = image.size.height / size.height
        let imgPoint = CGPoint(x: point.x * scaleX, y: point.y * scaleY)

        // Save undo state
        if undoStack.count >= maxUndoSteps { undoStack.removeFirst() }
        if let copy = image.copy() as? UIImage { undoStack.append(copy) }

        // Perform flood fill
        let uiColor = UIColor(selectedColor)
        if let filled = floodFill(image: image, at: imgPoint, with: uiColor) {
            coloredImage = filled
            coloredRegions += 1
            totalTaps += 1
            gameState = .playing(score: coloredRegions * 10, moves: totalTaps, timeElapsedMs: 0)
        }
    }

    func undo() {
        guard !undoStack.isEmpty else { return }
        coloredImage = undoStack.removeLast()
        coloredRegions = max(0, coloredRegions - 1)
    }

    func reset() {
        coloredImage = originalImage?.copy() as? UIImage
        undoStack = []
        coloredRegions = 0
        totalTaps = 0
    }

    func finishColoring() {
        let stars: Int
        if coloredRegions >= 10 { stars = 3 }
        else if coloredRegions >= 5 { stars = 2 }
        else { stars = 1 }
        gameState = .completed(won: true, score: coloredRegions * 10, stars: stars, moves: totalTaps, timeElapsedMs: 0)
    }

    func pause() { gameState = .paused }
    func resume() { gameState = .playing(score: coloredRegions * 10, moves: totalTaps, timeElapsedMs: 0) }

    // MARK: - Flood Fill (queue-based BFS)

    private func floodFill(image: UIImage, at point: CGPoint, with fillColor: UIColor) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height

        let x = Int(point.x)
        let y = Int(point.y)
        guard x >= 0 && x < width && y >= 0 && y < height else { return nil }

        let bytesPerPixel = 4
        let bytesPerRow = width * bytesPerPixel
        let bitsPerComponent = 8

        guard let context = CGContext(
            data: nil, width: width, height: height,
            bitsPerComponent: bitsPerComponent, bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let data = context.data else { return nil }

        let pixels = data.bindMemory(to: UInt8.self, capacity: width * height * bytesPerPixel)

        // Get target color at tap point
        let targetOffset = (y * width + x) * bytesPerPixel
        let targetR = pixels[targetOffset]
        let targetG = pixels[targetOffset + 1]
        let targetB = pixels[targetOffset + 2]

        // Get fill color components
        var fr: CGFloat = 0, fg: CGFloat = 0, fb: CGFloat = 0, fa: CGFloat = 0
        fillColor.getRed(&fr, green: &fg, blue: &fb, alpha: &fa)
        let fillR = UInt8(fr * 255)
        let fillG = UInt8(fg * 255)
        let fillB = UInt8(fb * 255)

        // Don't fill if already same color (tolerance 30)
        if abs(Int(targetR) - Int(fillR)) < 30 && abs(Int(targetG) - Int(fillG)) < 30 && abs(Int(targetB) - Int(fillB)) < 30 {
            return nil
        }

        // Don't fill dark outlines (near-black pixels are borders)
        if targetR < 50 && targetG < 50 && targetB < 50 { return nil }

        // BFS flood fill with tolerance
        let tolerance: Int = 40
        var queue: [(Int, Int)] = [(x, y)]
        var visited = Set<Int>()
        visited.insert(y * width + x)

        while !queue.isEmpty {
            let (cx, cy) = queue.removeFirst()
            let offset = (cy * width + cx) * bytesPerPixel

            // Fill pixel
            pixels[offset] = fillR
            pixels[offset + 1] = fillG
            pixels[offset + 2] = fillB
            pixels[offset + 3] = 255

            // Check 4 neighbors
            for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                let nx = cx + dx
                let ny = cy + dy
                let key = ny * width + nx
                if nx >= 0 && nx < width && ny >= 0 && ny < height && !visited.contains(key) {
                    visited.insert(key)
                    let nOffset = key * bytesPerPixel
                    let nr = pixels[nOffset]
                    let ng = pixels[nOffset + 1]
                    let nb = pixels[nOffset + 2]

                    if abs(Int(nr) - Int(targetR)) <= tolerance &&
                       abs(Int(ng) - Int(targetG)) <= tolerance &&
                       abs(Int(nb) - Int(targetB)) <= tolerance {
                        queue.append((nx, ny))
                    }
                }
            }
        }

        guard let resultImage = context.makeImage() else { return nil }
        return UIImage(cgImage: resultImage)
    }
}
