import Foundation

struct WatchHistory: Identifiable, Equatable {
    var id: String { mediaItemId + "_" + watchedAt.ISO8601Format() }
    let mediaItemId: String
    let watchedAt: Date
    let watchedPercentage: Float
    let positionTicks: Int64
}

struct ContinueWatchingItem: Identifiable, Equatable {
    var id: String { mediaItem.id }
    let mediaItem: MediaItem
    let watchedPercentage: Float
    let positionTicks: Int64
}

struct AutoplayConfig: Equatable {
    var isEnabled: Bool
    var countdownSeconds: Int
    var onlyInSeries: Bool

    static let `default` = AutoplayConfig(
        isEnabled: true,
        countdownSeconds: 5,
        onlyInSeries: false
    )
}
