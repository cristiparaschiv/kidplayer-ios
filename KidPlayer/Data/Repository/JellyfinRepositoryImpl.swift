import Foundation
import SwiftData
import UIKit
import os

/// Jellyfin repository implementation with offline-first caching strategy.
final class JellyfinRepositoryImpl: JellyfinRepositoryProtocol {
    private let apiClient: JellyfinAPIClient
    private let keychain: KeychainManager
    private let networkMonitor: NetworkMonitor
    private let modelContext: ModelContext
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Repository")

    init(
        apiClient: JellyfinAPIClient,
        keychain: KeychainManager,
        networkMonitor: NetworkMonitor,
        modelContext: ModelContext
    ) {
        self.apiClient = apiClient
        self.keychain = keychain
        self.networkMonitor = networkMonitor
        self.modelContext = modelContext

        // Configure API client if we have stored credentials
        if let server = keychain.getServerConfig() {
            apiClient.configure(baseUrl: server.url, authToken: server.authToken, userId: server.userId)
        }
    }

    func getServerConfig() async -> JellyfinServer? {
        keychain.getServerConfig()
    }

    func connectToServer(url: String) async throws -> ServerInfo {
        let dto = try await apiClient.getServerInfo(serverUrl: url)
        return dto.toDomain()
    }

    func authenticate(serverUrl: String, username: String, password: String) async throws -> JellyfinServer {
        let response = try await apiClient.authenticate(serverUrl: serverUrl, username: username, password: password)
        let server = JellyfinServer(
            url: serverUrl,
            username: response.User.Name,
            userId: response.User.Id,
            authToken: response.AccessToken
        )
        keychain.saveServerConfig(server)
        apiClient.configure(baseUrl: server.url, authToken: server.authToken, userId: server.userId)
        return server
    }

    func validateSession() async -> Bool {
        guard let server = keychain.getServerConfig() else { return false }
        guard networkMonitor.isOnline else { return true } // trust cached session offline

        do {
            _ = try await apiClient.getServerInfo(serverUrl: server.url)
            return true
        } catch {
            logger.warning("Session validation failed: \(error.localizedDescription)")
            return false
        }
    }

    func logout() async {
        keychain.clearServerConfig()
        apiClient.clearConfiguration()

        // Clear cached data
        try? modelContext.delete(model: MediaItemModel.self)
        try? modelContext.delete(model: LibraryModel.self)
        try? modelContext.save()
    }

    func getLibraries() async -> AppResult<[Library]> {
        guard networkMonitor.isOnline else {
            return loadCachedLibraries()
        }

        do {
            let response = try await apiClient.getLibraries()
            let libraries = response.Items.map { $0.toDomain() }

            // Cache libraries
            cacheLibraries(response.Items)

            return .success(libraries)
        } catch {
            logger.error("Failed to load libraries: \(error.localizedDescription)")
            let cached = loadCachedLibraries()
            if case .success(let items) = cached, !items.isEmpty {
                return cached
            }
            return .error(error.localizedDescription)
        }
    }

    func getMediaItems(libraryId: String?, limit: Int, startIndex: Int) async -> AppResult<PaginatedResult<MediaItem>> {
        let serverUrl = keychain.serverUrl ?? ""
        let userId = keychain.userId

        guard networkMonitor.isOnline else {
            return loadCachedMediaItems(libraryId: libraryId, limit: limit, startIndex: startIndex)
        }

        do {
            let response = try await apiClient.getItems(
                parentId: libraryId,
                limit: limit,
                startIndex: startIndex
            )
            let items = response.Items.map { $0.toDomain(serverUrl: serverUrl, userId: userId) }

            // Cache items
            cacheMediaItems(response.Items, serverUrl: serverUrl, userId: userId)

            let result = PaginatedResult(
                items: items,
                totalCount: response.TotalRecordCount,
                startIndex: response.StartIndex ?? startIndex,
                hasMore: startIndex + items.count < response.TotalRecordCount
            )
            return .success(result)
        } catch {
            logger.error("Failed to load media items: \(error.localizedDescription)")
            return .error(error.localizedDescription)
        }
    }

    func getMediaItem(id: String) async -> AppResult<MediaItem> {
        let serverUrl = keychain.serverUrl ?? ""
        let userId = keychain.userId

        do {
            let response = try await apiClient.getItems(
                ids: id,
                limit: 1,
                startIndex: 0
            )
            if let dto = response.Items.first {
                return .success(dto.toDomain(serverUrl: serverUrl, userId: userId))
            }

            // Fall back to cache
            let descriptor = FetchDescriptor<MediaItemModel>(
                predicate: #Predicate { $0.id == id }
            )
            if let cached = try? modelContext.fetch(descriptor).first {
                return .success(cached.toDomain())
            }

            return .error("Item not found")
        } catch {
            // Try cache on network error
            let descriptor = FetchDescriptor<MediaItemModel>(
                predicate: #Predicate { $0.id == id }
            )
            if let cached = try? modelContext.fetch(descriptor).first {
                return .success(cached.toDomain())
            }
            return .error(error.localizedDescription)
        }
    }

    func getRecentlyAdded(limit: Int) async -> AppResult<[MediaItem]> {
        let serverUrl = keychain.serverUrl ?? ""
        let userId = keychain.userId

        do {
            let items = try await apiClient.getLatestItems(limit: limit)
            return .success(items.map { $0.toDomain(serverUrl: serverUrl, userId: userId) })
        } catch {
            return .error(error.localizedDescription)
        }
    }

    func searchMediaItems(query: String) async -> AppResult<[MediaItem]> {
        let serverUrl = keychain.serverUrl ?? ""
        let userId = keychain.userId

        do {
            let response = try await apiClient.getItems(searchTerm: query)
            return .success(response.Items.map { $0.toDomain(serverUrl: serverUrl, userId: userId) })
        } catch {
            return .error(error.localizedDescription)
        }
    }

    func getPlaylists() async -> AppResult<[Playlist]> {
        do {
            let response = try await apiClient.getItems(
                includeItemTypes: "Playlist"
            )
            let playlists = response.Items.map { dto in
                Playlist(
                    id: dto.Id,
                    name: dto.Name,
                    itemCount: 0,
                    imageUrl: dto.ImageTags?["Primary"].map { tag in
                        "\(keychain.serverUrl ?? "")/Items/\(dto.Id)/Images/Primary?tag=\(tag)"
                    }
                )
            }
            return .success(playlists)
        } catch {
            return .error(error.localizedDescription)
        }
    }

    func getStreamingUrl(itemId: String) async -> String? {
        guard let baseUrl = keychain.serverUrl, let token = keychain.authToken,
              let userId = keychain.userId else { return nil }
        let base = baseUrl.hasSuffix("/") ? String(baseUrl.dropLast()) : baseUrl

        // Use Jellyfin's HLS transcoding endpoint for guaranteed AVPlayer compatibility.
        // This handles MKV, x265, and other formats that AVPlayer can't direct-play.
        let deviceId = UIDevice.current.identifierForVendor?.uuidString ?? "kidplayer-ipad"

        var components = URLComponents(string: "\(base)/Videos/\(itemId)/master.m3u8")!
        components.queryItems = [
            URLQueryItem(name: "DeviceId", value: deviceId),
            URLQueryItem(name: "MediaSourceId", value: itemId),
            URLQueryItem(name: "VideoCodec", value: "h264"),
            URLQueryItem(name: "AudioCodec", value: "aac"),
            URLQueryItem(name: "MaxAudioChannels", value: "6"),
            URLQueryItem(name: "TranscodingMaxAudioChannels", value: "6"),
            URLQueryItem(name: "VideoBitRate", value: "20000000"),      // 20 Mbps
            URLQueryItem(name: "AudioBitRate", value: "320000"),        // 320 kbps
            URLQueryItem(name: "MaxWidth", value: "1920"),              // Up to 1080p
            URLQueryItem(name: "MaxHeight", value: "1080"),
            URLQueryItem(name: "RequireAvc", value: "false"),
            URLQueryItem(name: "SegmentContainer", value: "ts"),
            URLQueryItem(name: "MinSegments", value: "1"),
            URLQueryItem(name: "BreakOnNonKeyFrames", value: "true"),
            URLQueryItem(name: "TranscodeReasons", value: "ContainerNotSupported"),
            URLQueryItem(name: "PlaySessionId", value: UUID().uuidString.replacingOccurrences(of: "-", with: "")),
            URLQueryItem(name: "api_key", value: token)
        ]

        return components.url?.absoluteString
    }

    func getImageUrl(itemId: String, imageTag: String?, type: ImageType) -> String? {
        guard let baseUrl = keychain.serverUrl else { return nil }
        var url = "\(baseUrl)/Items/\(itemId)/Images/\(type.rawValue)"
        if let tag = imageTag {
            url += "?tag=\(tag)"
        }
        return url
    }

    func reportPlaybackStarted(itemId: String, positionTicks: Int64) async {
        guard networkMonitor.isOnline else { return }
        let info = PlaybackStartDTO(ItemId: itemId, CanSeek: true, IsPaused: false, IsMuted: false, PositionTicks: positionTicks)
        try? await apiClient.reportPlaybackStarted(info)
    }

    func reportPlaybackProgress(itemId: String, positionTicks: Int64, isPaused: Bool) async {
        guard networkMonitor.isOnline else { return }
        let info = PlaybackProgressDTO(ItemId: itemId, PositionTicks: positionTicks, CanSeek: true, IsPaused: isPaused, IsMuted: false)
        try? await apiClient.reportPlaybackProgress(info)
    }

    func reportPlaybackStopped(itemId: String, positionTicks: Int64) async {
        guard networkMonitor.isOnline else { return }
        let info = PlaybackStopDTO(ItemId: itemId, PositionTicks: positionTicks)
        try? await apiClient.reportPlaybackStopped(info)
    }

    // MARK: - Caching Helpers

    private func cacheLibraries(_ dtos: [LibraryDTO]) {
        let userId = keychain.userId
        for dto in dtos {
            let model = LibraryModel(id: dto.Id, name: dto.Name, collectionType: dto.CollectionType, userId: userId)
            modelContext.insert(model)
        }
        try? modelContext.save()
    }

    private func loadCachedLibraries() -> AppResult<[Library]> {
        let descriptor = FetchDescriptor<LibraryModel>()
        let models = (try? modelContext.fetch(descriptor)) ?? []
        return .success(models.map { $0.toDomain() })
    }

    private func cacheMediaItems(_ dtos: [MediaItemDTO], serverUrl: String, userId: String?) {
        for dto in dtos {
            let item = dto.toDomain(serverUrl: serverUrl, userId: userId)
            let model = MediaItemModel(
                id: item.id, title: item.title, overview: item.overview,
                thumbnailUrl: item.thumbnailUrl, backdropUrl: item.backdropUrl,
                duration: item.duration, mediaType: item.type.rawValue,
                seriesName: item.seriesName, seasonNumber: item.seasonNumber,
                episodeNumber: item.episodeNumber, year: item.year,
                libraryId: item.libraryId, userId: item.userId,
                playbackPositionTicks: item.playbackPositionTicks,
                watchedPercentage: item.watchedPercentage,
                addedTimestamp: item.addedTimestamp, isFavorite: item.isFavorite
            )
            modelContext.insert(model)
        }
        try? modelContext.save()
    }

    private func loadCachedMediaItems(libraryId: String?, limit: Int, startIndex: Int) -> AppResult<PaginatedResult<MediaItem>> {
        var descriptor = FetchDescriptor<MediaItemModel>()
        if let libraryId {
            descriptor.predicate = #Predicate { $0.libraryId == libraryId }
        }
        descriptor.fetchLimit = limit
        descriptor.fetchOffset = startIndex

        let models = (try? modelContext.fetch(descriptor)) ?? []
        let items = models.map { $0.toDomain() }

        return .success(PaginatedResult(
            items: items,
            totalCount: items.count,
            startIndex: startIndex,
            hasMore: false
        ))
    }
}
