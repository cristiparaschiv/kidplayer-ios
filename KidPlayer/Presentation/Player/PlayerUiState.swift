import Foundation

struct PlayerUiState: Equatable {
    var mediaItem: MediaItem?
    var streamingUrl: String?
    var isLoading: Bool = true
    var isPlaying: Bool = false
    var isBuffering: Bool = false
    var currentPositionMs: Int64 = 0
    var durationMs: Int64 = 0
    var error: String?
    var playerReady: Bool = false

    // Autoplay
    var autoplayCountdown: Int = 0
    var nextMediaItem: MediaItem?

    // Playback context
    var isOfflinePlayback: Bool = false
    var resumePositionMs: Int64 = 0
    var hasResumedPlayback: Bool = false

    // Screen time
    var screenTimeRemaining: Int? = nil
    var isTimeLimitReached: Bool = false

    // Recommendations
    var recommendedVideos: [MediaItem] = []

    var hasError: Bool { error != nil }

    var progress: Float {
        guard durationMs > 0 else { return 0 }
        return Float(currentPositionMs) / Float(durationMs)
    }

    var formattedPosition: String {
        formatMs(currentPositionMs)
    }

    var formattedDuration: String {
        formatMs(durationMs)
    }

    var isAutoplayActive: Bool {
        autoplayCountdown > 0 && nextMediaItem != nil
    }

    private func formatMs(_ ms: Int64) -> String {
        let totalSeconds = ms / 1000
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }
}
