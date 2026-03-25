import Foundation

protocol FavoritesRepositoryProtocol {
    /// Get all favorite media item IDs as an async stream
    func observeFavorites() -> AsyncStream<[MediaItem]>

    /// Get current favorite IDs
    func getFavoriteIds() async -> Set<String>

    /// Toggle favorite status, returns new favorite state
    func toggleFavorite(mediaItemId: String) async throws -> Bool

    /// Check if an item is favorited
    func isFavorite(mediaItemId: String) async -> Bool
}
