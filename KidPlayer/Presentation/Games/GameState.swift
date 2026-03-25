import Foundation

/// Common game state for all mini-games
enum GameState: Equatable {
    case loading
    case ready
    case playing(score: Int, moves: Int, timeElapsedMs: Int64)
    case paused
    case completed(won: Bool, score: Int, stars: Int, moves: Int, timeElapsedMs: Int64)

    var isPlaying: Bool {
        if case .playing = self { return true }
        return false
    }

    var isCompleted: Bool {
        if case .completed = self { return true }
        return false
    }

    var score: Int {
        switch self {
        case .playing(let score, _, _): return score
        case .completed(_, let score, _, _, _): return score
        default: return 0
        }
    }
}

/// Difficulty levels for ages 5-7
enum Difficulty: String, CaseIterable, Codable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"

    var starMultiplier: Int {
        switch self {
        case .easy: 1
        case .medium: 2
        case .hard: 3
        }
    }
}

/// Game configuration
struct GameConfig {
    var difficulty: Difficulty = .easy
    var soundEnabled: Bool = true
    var hapticEnabled: Bool = true
}

/// Game info for the selection hub
struct GameInfo: Identifiable, Equatable {
    let id: String
    let name: String
    let iconName: String     // Asset catalog image name
    let backgroundColor: UInt // Color hex for card tint
    let isAvailable: Bool

    static func == (lhs: GameInfo, rhs: GameInfo) -> Bool {
        lhs.id == rhs.id
    }
}

/// Calculate stars earned based on score percentage
func calculateStars(scorePercent: Int, difficulty: Difficulty = .easy, isPerfect: Bool = false) -> Int {
    var stars: Int
    if scorePercent >= 90 {
        stars = 3
    } else if scorePercent >= 70 {
        stars = 2
    } else if scorePercent >= 50 {
        stars = 1
    } else {
        stars = 0
    }

    // Perfect score bonus
    if isPerfect { stars += 2 }

    return stars
}
