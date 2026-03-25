import Foundation
import SwiftData

@Model
final class MediaItemModel {
    @Attribute(.unique) var id: String
    var title: String
    var overview: String?
    var thumbnailUrl: String?
    var backdropUrl: String?
    var duration: Int64
    var mediaType: String // "Movie", "Episode", "Video"
    var seriesName: String?
    var seasonNumber: Int?
    var episodeNumber: Int?
    var year: Int?
    var isDownloaded: Bool
    var downloadProgress: Float
    var localFilePath: String?
    var libraryId: String?
    var userId: String?
    var playbackPositionTicks: Int64
    var watchedPercentage: Float
    var addedTimestamp: Date?
    var isFavorite: Bool
    var cachedAt: Date

    init(
        id: String, title: String, overview: String? = nil,
        thumbnailUrl: String? = nil, backdropUrl: String? = nil,
        duration: Int64 = 0, mediaType: String = "Video",
        seriesName: String? = nil, seasonNumber: Int? = nil, episodeNumber: Int? = nil,
        year: Int? = nil, isDownloaded: Bool = false, downloadProgress: Float = 0,
        localFilePath: String? = nil, libraryId: String? = nil, userId: String? = nil,
        playbackPositionTicks: Int64 = 0, watchedPercentage: Float = 0,
        addedTimestamp: Date? = nil, isFavorite: Bool = false
    ) {
        self.id = id
        self.title = title
        self.overview = overview
        self.thumbnailUrl = thumbnailUrl
        self.backdropUrl = backdropUrl
        self.duration = duration
        self.mediaType = mediaType
        self.seriesName = seriesName
        self.seasonNumber = seasonNumber
        self.episodeNumber = episodeNumber
        self.year = year
        self.isDownloaded = isDownloaded
        self.downloadProgress = downloadProgress
        self.localFilePath = localFilePath
        self.libraryId = libraryId
        self.userId = userId
        self.playbackPositionTicks = playbackPositionTicks
        self.watchedPercentage = watchedPercentage
        self.addedTimestamp = addedTimestamp
        self.isFavorite = isFavorite
        self.cachedAt = Date()
    }

    func toDomain() -> MediaItem {
        MediaItem(
            id: id, title: title, overview: overview,
            thumbnailUrl: thumbnailUrl, backdropUrl: backdropUrl,
            duration: duration,
            type: MediaType(rawValue: mediaType) ?? .unknown,
            seriesName: seriesName, seasonNumber: seasonNumber,
            episodeNumber: episodeNumber, year: year,
            isDownloaded: isDownloaded, downloadProgress: downloadProgress,
            localFilePath: localFilePath, libraryId: libraryId, userId: userId,
            playbackPositionTicks: playbackPositionTicks,
            watchedPercentage: watchedPercentage,
            addedTimestamp: addedTimestamp, isFavorite: isFavorite
        )
    }

    func update(from item: MediaItem) {
        title = item.title
        overview = item.overview
        thumbnailUrl = item.thumbnailUrl
        backdropUrl = item.backdropUrl
        duration = item.duration
        mediaType = item.type.rawValue
        seriesName = item.seriesName
        seasonNumber = item.seasonNumber
        episodeNumber = item.episodeNumber
        year = item.year
        playbackPositionTicks = item.playbackPositionTicks
        watchedPercentage = item.watchedPercentage
        addedTimestamp = item.addedTimestamp
        isFavorite = item.isFavorite
        cachedAt = Date()
    }
}

@Model
final class LibraryModel {
    @Attribute(.unique) var id: String
    var name: String
    var collectionType: String?
    var userId: String?

    init(id: String, name: String, collectionType: String? = nil, userId: String? = nil) {
        self.id = id
        self.name = name
        self.collectionType = collectionType
        self.userId = userId
    }

    func toDomain() -> Library {
        Library(id: id, name: name, collectionType: collectionType)
    }
}

@Model
final class DownloadModel {
    @Attribute(.unique) var id: String
    var mediaItemId: String
    var userId: String?
    var status: String // "pending", "downloading", "completed", "failed", "cancelled"
    var progress: Float
    var downloadedBytes: Int64
    var totalBytes: Int64
    var localFilePath: String?
    var errorMessage: String?
    var startedAt: Date
    var completedAt: Date?

    init(
        id: String, mediaItemId: String, userId: String? = nil,
        status: String = "pending", progress: Float = 0,
        downloadedBytes: Int64 = 0, totalBytes: Int64 = 0,
        localFilePath: String? = nil, errorMessage: String? = nil
    ) {
        self.id = id
        self.mediaItemId = mediaItemId
        self.userId = userId
        self.status = status
        self.progress = progress
        self.downloadedBytes = downloadedBytes
        self.totalBytes = totalBytes
        self.localFilePath = localFilePath
        self.errorMessage = errorMessage
        self.startedAt = Date()
    }
}

@Model
final class WatchHistoryModel {
    var mediaItemId: String
    var watchedAt: Date
    var watchedPercentage: Float
    var positionTicks: Int64

    init(mediaItemId: String, watchedPercentage: Float, positionTicks: Int64) {
        self.mediaItemId = mediaItemId
        self.watchedAt = Date()
        self.watchedPercentage = watchedPercentage
        self.positionTicks = positionTicks
    }
}

@Model
final class FavoriteModel {
    @Attribute(.unique) var mediaItemId: String
    var userId: String?
    var addedAt: Date

    init(mediaItemId: String, userId: String? = nil) {
        self.mediaItemId = mediaItemId
        self.userId = userId
        self.addedAt = Date()
    }
}

@Model
final class SearchHistoryModel {
    var query: String
    var searchedAt: Date

    init(query: String) {
        self.query = query
        self.searchedAt = Date()
    }
}

@Model
final class PlayerRewardModel {
    @Attribute(.unique) var id: Int // always 1
    var totalStars: Int
    var lastUpdated: Date

    init(totalStars: Int = 0) {
        self.id = 1
        self.totalStars = totalStars
        self.lastUpdated = Date()
    }
}
