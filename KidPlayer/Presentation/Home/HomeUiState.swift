import Foundation

/// UI state for the Home screen
struct HomeUiState: Equatable {
    // Server configuration
    var isServerConfigured: Bool = true

    // Media items displayed in grid
    var mediaItems: [MediaItem] = []

    // Libraries for filtering
    var libraries: [Library] = []
    var selectedLibraryId: String? = nil

    // Playlists (shown as additional tabs)
    var playlists: [Playlist] = []
    var selectedPlaylistId: String? = nil

    // Favorites
    var favoriteIds: Set<String> = []

    // Recently added videos (horizontal row)
    var recentlyAddedItems: [MediaItem] = []

    // Pagination
    var totalItemCount: Int = 0
    var hasMoreItems: Bool = false
    var currentPage: Int = 0
    var isLoadingMore: Bool = false

    // Loading states
    var isLoading: Bool = false
    var isRefreshing: Bool = false
    var error: String? = nil
    var errorType: ErrorType = .genericError

    var isEmpty: Bool {
        mediaItems.isEmpty && !isLoading
    }

    var hasError: Bool {
        error != nil
    }

    var canLoadMore: Bool {
        hasMoreItems && !isLoading && !isLoadingMore
    }

    /// Whether we're on the "All Videos" tab (no specific library or playlist selected)
    var isAllVideosTab: Bool {
        selectedLibraryId == nil && selectedPlaylistId == nil
    }
}

enum ErrorType: Equatable {
    case networkError
    case noContent
    case genericError
    case offline
    case serverError
}
