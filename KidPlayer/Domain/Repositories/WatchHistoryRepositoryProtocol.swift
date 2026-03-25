import Foundation

protocol WatchHistoryRepositoryProtocol {
    /// Record a watch event
    func recordWatch(mediaItemId: String, watchedPercentage: Float, positionTicks: Int64) async

    /// Get continue watching items (items with partial progress)
    func getContinueWatching() async -> [ContinueWatchingItem]

    /// Get watch history for a specific item
    func getWatchHistory(mediaItemId: String) async -> [WatchHistory]
}
