import Foundation

enum MediaType: String, Codable, CaseIterable {
    case movie = "Movie"
    case episode = "Episode"
    case video = "Video"
    case unknown = "Unknown"
}

struct MediaItem: Identifiable, Equatable, Hashable {
    let id: String
    let title: String
    let overview: String?
    let thumbnailUrl: String?
    let backdropUrl: String?
    let duration: Int64 // Jellyfin ticks (10,000 ticks = 1ms)
    let type: MediaType
    let seriesName: String?
    let seasonNumber: Int?
    let episodeNumber: Int?
    let year: Int?
    let isDownloaded: Bool
    let downloadProgress: Float
    let localFilePath: String?
    let libraryId: String?
    let userId: String?
    let playbackPositionTicks: Int64
    let watchedPercentage: Float
    let addedTimestamp: Date?
    let isFavorite: Bool

    /// Duration in seconds
    var durationSeconds: Double {
        Double(duration) / 10_000_000
    }

    /// Duration formatted as "MM:SS" or "H:MM:SS"
    var formattedDuration: String {
        let totalSeconds = Int(durationSeconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }

    /// Resume position in seconds
    var resumePositionSeconds: Double {
        Double(playbackPositionTicks) / 10_000_000
    }

    /// Display title including series/episode info
    var displayTitle: String {
        if let seriesName, let seasonNumber, let episodeNumber {
            return "\(seriesName) S\(seasonNumber)E\(episodeNumber) - \(title)"
        }
        return title
    }
}
