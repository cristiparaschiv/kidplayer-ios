import Foundation
import SwiftData
import os

@Observable
final class HomeViewModel {
    private let repository: JellyfinRepositoryProtocol
    private let networkMonitor: NetworkMonitor
    private let downloadManager: VideoDownloadManager
    private let modelContext: ModelContext
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Home")

    private(set) var uiState = HomeUiState()

    private let pageSize = 100

    init(repository: JellyfinRepositoryProtocol, networkMonitor: NetworkMonitor, downloadManager: VideoDownloadManager, modelContext: ModelContext) {
        self.repository = repository
        self.networkMonitor = networkMonitor
        self.downloadManager = downloadManager
        self.modelContext = modelContext
    }

    // MARK: - Initial Load

    func load() {
        Task { @MainActor in
            guard let _ = await repository.getServerConfig() else {
                uiState.isServerConfigured = false
                return
            }
            uiState.isServerConfigured = true
            loadFavorites()
            await loadLibraries()
            await loadPlaylists()
            await loadRecentlyAdded()
        }
    }

    // MARK: - Libraries

    private func loadLibraries() async {
        uiState.isLoading = true
        uiState.error = nil

        switch await repository.getLibraries() {
        case .success(let libraries):
            let videoLibraries = libraries.filter { $0.isVideoLibrary() }
            uiState.libraries = videoLibraries
            uiState.isLoading = false
            await loadMediaItems(libraryId: nil)
        case .error(let message):
            logger.error("Error loading libraries: \(message ?? "unknown")")
            uiState.isLoading = false
            uiState.error = message
            uiState.errorType = classifyError(message)
        case .loading:
            break
        }
    }

    // MARK: - Playlists

    private func loadPlaylists() async {
        switch await repository.getPlaylists() {
        case .success(let playlists):
            uiState.playlists = playlists
        case .error(let message):
            logger.warning("Error loading playlists: \(message ?? "unknown")")
        case .loading:
            break
        }
    }

    // MARK: - Recently Added

    private func loadRecentlyAdded() async {
        switch await repository.getRecentlyAdded(limit: 10) {
        case .success(let items):
            uiState.recentlyAddedItems = items
        case .error(let message):
            logger.warning("Error loading recently added: \(message ?? "unknown")")
        case .loading:
            break
        }
    }

    // MARK: - Media Items

    private func loadMediaItems(libraryId: String?, playlistId: String? = nil) async {
        uiState.isLoading = true
        uiState.error = nil
        uiState.currentPage = 0
        uiState.mediaItems = []

        let parentId = playlistId ?? libraryId

        switch await repository.getMediaItems(libraryId: parentId, limit: pageSize, startIndex: 0) {
        case .success(let result):
            // Shuffle for kids to discover new content
            uiState.mediaItems = result.items.shuffled()
            uiState.selectedLibraryId = playlistId == nil ? libraryId : nil
            uiState.selectedPlaylistId = playlistId
            uiState.totalItemCount = result.totalCount
            uiState.hasMoreItems = result.hasMore
            uiState.currentPage = 0
            uiState.isLoading = false
        case .error(let message):
            logger.error("Error loading media items: \(message ?? "unknown")")
            uiState.isLoading = false
            uiState.error = message
            uiState.errorType = classifyError(message)
        case .loading:
            break
        }
    }

    // MARK: - Pagination

    func loadMoreItems() {
        guard uiState.canLoadMore else { return }

        Task { @MainActor in
            let nextPage = uiState.currentPage + 1
            let startIndex = nextPage * pageSize

            uiState.isLoadingMore = true
            uiState.error = nil

            let parentId = uiState.selectedPlaylistId ?? uiState.selectedLibraryId

            switch await repository.getMediaItems(libraryId: parentId, limit: pageSize, startIndex: startIndex) {
            case .success(let result):
                uiState.mediaItems += result.items
                uiState.totalItemCount = result.totalCount
                uiState.hasMoreItems = result.hasMore
                uiState.currentPage = nextPage
                uiState.isLoadingMore = false
            case .error(let message):
                logger.error("Error loading more items: \(message ?? "unknown")")
                uiState.isLoadingMore = false
                uiState.error = message
                uiState.errorType = classifyError(message)
            case .loading:
                break
            }
        }
    }

    // MARK: - Tab Selection

    func selectLibrary(_ libraryId: String?) {
        Task { @MainActor in
            await loadMediaItems(libraryId: libraryId, playlistId: nil)
        }
    }

    func selectPlaylist(_ playlistId: String) {
        Task { @MainActor in
            await loadMediaItems(libraryId: nil, playlistId: playlistId)
        }
    }

    // MARK: - Refresh

    func refresh() {
        Task { @MainActor in
            uiState.isRefreshing = true

            // Reload libraries
            if case .success(let libs) = await repository.getLibraries() {
                uiState.libraries = libs.filter { $0.isVideoLibrary() }
            }

            // Reload playlists
            if case .success(let playlists) = await repository.getPlaylists() {
                uiState.playlists = playlists
            }

            // Reload recently added
            if case .success(let recent) = await repository.getRecentlyAdded(limit: 10) {
                uiState.recentlyAddedItems = recent
            }

            // Reload media items
            let parentId = uiState.selectedPlaylistId ?? uiState.selectedLibraryId
            if case .success(let result) = await repository.getMediaItems(libraryId: parentId, limit: pageSize, startIndex: 0) {
                uiState.mediaItems = result.items.shuffled()
                uiState.totalItemCount = result.totalCount
                uiState.hasMoreItems = result.hasMore
                uiState.currentPage = 0
                uiState.error = nil
            }

            uiState.isRefreshing = false
        }
    }

    func retry() {
        if uiState.libraries.isEmpty {
            Task { @MainActor in
                await loadLibraries()
                await loadPlaylists()
            }
        } else {
            Task { @MainActor in
                await loadMediaItems(
                    libraryId: uiState.selectedLibraryId,
                    playlistId: uiState.selectedPlaylistId
                )
            }
        }
    }

    func dismissError() {
        uiState.error = nil
    }

    // MARK: - Favorites

    func toggleFavorite(_ mediaItemId: String) {
        let descriptor = FetchDescriptor<FavoriteModel>(
            predicate: #Predicate { $0.mediaItemId == mediaItemId }
        )

        if let existing = try? modelContext.fetch(descriptor).first {
            // Remove favorite
            modelContext.delete(existing)
            uiState.favoriteIds.remove(mediaItemId)
        } else {
            // Add favorite
            let favorite = FavoriteModel(mediaItemId: mediaItemId)
            modelContext.insert(favorite)
            uiState.favoriteIds.insert(mediaItemId)
        }
        try? modelContext.save()
    }

    private func loadFavorites() {
        let descriptor = FetchDescriptor<FavoriteModel>()
        if let favorites = try? modelContext.fetch(descriptor) {
            uiState.favoriteIds = Set(favorites.map(\.mediaItemId))
        }
    }

    // MARK: - Downloads

    func downloadVideo(_ mediaItemId: String) {
        guard let item = uiState.mediaItems.first(where: { $0.id == mediaItemId }) else { return }
        downloadManager.startDownload(mediaItemId: mediaItemId, title: item.title)
    }

    func isDownloaded(_ mediaItemId: String) -> Bool {
        downloadManager.isDownloaded(mediaItemId: mediaItemId)
    }

    func isDownloading(_ mediaItemId: String) -> Bool {
        downloadManager.isDownloading(mediaItemId: mediaItemId)
    }

    // MARK: - Error Classification

    private func classifyError(_ message: String?) -> ErrorType {
        guard let message else { return .genericError }
        if !networkMonitor.isOnline { return .offline }
        let lower = message.lowercased()
        if lower.contains("timeout") || lower.contains("connect") || lower.contains("network") {
            return .networkError
        }
        return .genericError
    }
}
