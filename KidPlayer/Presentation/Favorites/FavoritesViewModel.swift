import Foundation
import SwiftData
import os

@Observable
final class FavoritesViewModel {
    private let repository: JellyfinRepositoryProtocol
    private let modelContext: ModelContext
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Favorites")

    var favorites: [MediaItem] = []
    var isLoading = false
    var error: String?

    var isEmpty: Bool {
        favorites.isEmpty && !isLoading
    }

    init(repository: JellyfinRepositoryProtocol, modelContext: ModelContext) {
        self.repository = repository
        self.modelContext = modelContext
    }

    // MARK: - Load

    func load() {
        isLoading = true

        // Load favorites from local database
        let descriptor = FetchDescriptor<FavoriteModel>(
            sortBy: [SortDescriptor(\.addedAt, order: .reverse)]
        )

        if let favoriteModels = try? modelContext.fetch(descriptor) {
            let favoriteIds = Set(favoriteModels.map(\.mediaItemId))

            // Get the full media items for each favorite
            let itemDescriptor = FetchDescriptor<MediaItemModel>()
            if let allItems = try? modelContext.fetch(itemDescriptor) {
                favorites = allItems
                    .filter { favoriteIds.contains($0.id) }
                    .map { $0.toDomain() }
            }
        }

        isLoading = false
    }

    func refresh() {
        load()
    }

    // MARK: - Toggle Favorite

    func toggleFavorite(_ mediaItemId: String) {
        // Check if already favorited
        let descriptor = FetchDescriptor<FavoriteModel>(
            predicate: #Predicate { $0.mediaItemId == mediaItemId }
        )

        if let existing = try? modelContext.fetch(descriptor).first {
            // Remove favorite
            modelContext.delete(existing)
            favorites.removeAll { $0.id == mediaItemId }
            logger.info("Removed favorite: \(mediaItemId)")
        } else {
            // Add favorite
            let favorite = FavoriteModel(
                mediaItemId: mediaItemId,
                userId: nil // Will be set properly when we have user context
            )
            modelContext.insert(favorite)
            logger.info("Added favorite: \(mediaItemId)")

            // Add the media item to favorites list
            let itemDescriptor = FetchDescriptor<MediaItemModel>(
                predicate: #Predicate { $0.id == mediaItemId }
            )
            if let item = try? modelContext.fetch(itemDescriptor).first {
                favorites.insert(item.toDomain(), at: 0)
            }
        }

        try? modelContext.save()
    }

    func isFavorite(_ mediaItemId: String) -> Bool {
        favorites.contains { $0.id == mediaItemId }
    }
}
