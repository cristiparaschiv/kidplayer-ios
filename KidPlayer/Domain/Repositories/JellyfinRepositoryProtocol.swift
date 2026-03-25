import Foundation

protocol JellyfinRepositoryProtocol {
    /// Get stored server configuration, or nil if not configured
    func getServerConfig() async -> JellyfinServer?

    /// Test connectivity to a Jellyfin server
    func connectToServer(url: String) async throws -> ServerInfo

    /// Authenticate with username and password
    func authenticate(serverUrl: String, username: String, password: String) async throws -> JellyfinServer

    /// Validate the current session token
    func validateSession() async -> Bool

    /// Clear stored credentials
    func logout() async

    /// Get all user libraries
    func getLibraries() async -> AppResult<[Library]>

    /// Get media items with pagination
    func getMediaItems(libraryId: String?, limit: Int, startIndex: Int) async -> AppResult<PaginatedResult<MediaItem>>

    /// Get a single media item by ID
    func getMediaItem(id: String) async -> AppResult<MediaItem>

    /// Get recently added items
    func getRecentlyAdded(limit: Int) async -> AppResult<[MediaItem]>

    /// Search media items
    func searchMediaItems(query: String) async -> AppResult<[MediaItem]>

    /// Get user playlists
    func getPlaylists() async -> AppResult<[Playlist]>

    /// Get the streaming URL for a media item
    func getStreamingUrl(itemId: String) async -> String?

    /// Get the image URL for a media item
    func getImageUrl(itemId: String, imageTag: String?, type: ImageType) -> String?

    /// Report playback started
    func reportPlaybackStarted(itemId: String, positionTicks: Int64) async

    /// Report playback progress
    func reportPlaybackProgress(itemId: String, positionTicks: Int64, isPaused: Bool) async

    /// Report playback stopped
    func reportPlaybackStopped(itemId: String, positionTicks: Int64) async
}

enum ImageType: String {
    case primary = "Primary"
    case backdrop = "Backdrop"
}

struct ServerInfo {
    let id: String
    let serverName: String
    let version: String
}
