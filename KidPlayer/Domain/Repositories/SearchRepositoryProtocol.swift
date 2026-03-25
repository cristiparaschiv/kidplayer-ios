import Foundation

protocol SearchRepositoryProtocol {
    /// Search media items by query
    func search(query: String) async -> AppResult<[MediaItem]>

    /// Get recent search queries
    func getSearchHistory() async -> [String]

    /// Save a search query to history
    func addSearchHistory(query: String) async

    /// Clear all search history
    func clearSearchHistory() async
}
