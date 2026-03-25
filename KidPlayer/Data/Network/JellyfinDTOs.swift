import Foundation

// MARK: - Authentication

struct AuthRequestDTO: Encodable {
    let Username: String
    let Pw: String
}

struct AuthResponseDTO: Decodable {
    let AccessToken: String
    let User: UserDTO

    struct UserDTO: Decodable {
        let Id: String
        let Name: String
        let ServerId: String?
    }
}

// MARK: - Server Info

struct ServerInfoDTO: Decodable {
    let Id: String?
    let ServerName: String?
    let Version: String?
    let OperatingSystem: String?
}

// MARK: - Libraries

struct LibrariesResponseDTO: Decodable {
    let Items: [LibraryDTO]
    let TotalRecordCount: Int?
}

struct LibraryDTO: Decodable {
    let Id: String
    let Name: String
    let CollectionType: String?
    let ServerId: String?
}

// MARK: - Media Items

struct ItemsResponseDTO: Decodable {
    let Items: [MediaItemDTO]
    let TotalRecordCount: Int
    let StartIndex: Int?
}

struct MediaItemDTO: Decodable {
    let Id: String
    let Name: String
    let ItemType: String?

    enum CodingKeys: String, CodingKey {
        case Id, Name, Overview, RunTimeTicks, ProductionYear
        case IndexNumber, ParentIndexNumber, SeriesName, SeriesId, SeasonId
        case ImageTags, BackdropImageTags, UserData, MediaType
        case IsFolder, ParentId, DateCreated
        case ItemType = "Type"
    }
    let Overview: String?
    let RunTimeTicks: Int64?
    let ProductionYear: Int?
    let IndexNumber: Int?        // episode number
    let ParentIndexNumber: Int?  // season number
    let SeriesName: String?
    let SeriesId: String?
    let SeasonId: String?
    let ImageTags: [String: String]?
    let BackdropImageTags: [String]?
    let UserData: UserDataDTO?
    let MediaType: String?
    let IsFolder: Bool?
    let ParentId: String?
    let DateCreated: String?
}

struct UserDataDTO: Decodable {
    let PlaybackPositionTicks: Int64?
    let PlayCount: Int?
    let IsFavorite: Bool?
    let Played: Bool?
}

// MARK: - Playback Reporting

struct PlaybackStartDTO: Encodable {
    let ItemId: String
    let CanSeek: Bool
    let IsPaused: Bool
    let IsMuted: Bool
    let PositionTicks: Int64
}

struct PlaybackProgressDTO: Encodable {
    let ItemId: String
    let PositionTicks: Int64
    let CanSeek: Bool
    let IsPaused: Bool
    let IsMuted: Bool
}

struct PlaybackStopDTO: Encodable {
    let ItemId: String
    let PositionTicks: Int64
}

// MARK: - DTO to Domain Mapping

extension MediaItemDTO {
    func toDomain(serverUrl: String, userId: String?) -> MediaItem {
        let primaryTag = ImageTags?["Primary"]
        let backdropTag = BackdropImageTags?.first

        let thumbnailUrl: String? = primaryTag.map {
            "\(serverUrl)/Items/\(Id)/Images/Primary?tag=\($0)"
        }
        let backdropUrl: String? = backdropTag.map {
            "\(serverUrl)/Items/\(Id)/Images/Backdrop?tag=\($0)"
        }

        let mediaType: MediaType
        switch ItemType?.lowercased() {
        case "movie": mediaType = .movie
        case "episode": mediaType = .episode
        case "video": mediaType = .video
        default: mediaType = .unknown
        }

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let addedDate = DateCreated.flatMap { dateFormatter.date(from: $0) }

        return MediaItem(
            id: Id,
            title: Name,
            overview: Overview,
            thumbnailUrl: thumbnailUrl,
            backdropUrl: backdropUrl,
            duration: RunTimeTicks ?? 0,
            type: mediaType,
            seriesName: SeriesName,
            seasonNumber: ParentIndexNumber,
            episodeNumber: IndexNumber,
            year: ProductionYear,
            isDownloaded: false,
            downloadProgress: 0,
            localFilePath: nil,
            libraryId: ParentId,
            userId: userId,
            playbackPositionTicks: UserData?.PlaybackPositionTicks ?? 0,
            watchedPercentage: {
                guard let position = UserData?.PlaybackPositionTicks,
                      let total = RunTimeTicks, total > 0 else { return 0 }
                return Float(position) / Float(total)
            }(),
            addedTimestamp: addedDate,
            isFavorite: UserData?.IsFavorite ?? false
        )
    }
}

extension LibraryDTO {
    func toDomain() -> Library {
        Library(id: Id, name: Name, collectionType: CollectionType)
    }
}

extension ServerInfoDTO {
    func toDomain() -> ServerInfo {
        ServerInfo(
            id: Id ?? "",
            serverName: ServerName ?? "Jellyfin Server",
            version: Version ?? ""
        )
    }
}
