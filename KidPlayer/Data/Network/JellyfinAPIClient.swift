import Foundation
import UIKit
import os

/// HTTP client for all Jellyfin API communication.
/// Supports dynamic base URL and token-based authentication.
final class JellyfinAPIClient {
    private let session: URLSession
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "API")

    private var baseUrl: String?
    private var authToken: String?
    private var userId: String?

    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        return encoder
    }()

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        return decoder
    }()

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        self.session = URLSession(configuration: config)
    }

    // MARK: - Configuration

    func configure(baseUrl: String, authToken: String?, userId: String?) {
        self.baseUrl = baseUrl.hasSuffix("/") ? String(baseUrl.dropLast()) : baseUrl
        self.authToken = authToken
        self.userId = userId
    }

    func clearConfiguration() {
        baseUrl = nil
        authToken = nil
        userId = nil
    }

    var isConfigured: Bool {
        baseUrl != nil && authToken != nil && userId != nil
    }

    // MARK: - Server Info

    func getServerInfo(serverUrl: String) async throws -> ServerInfoDTO {
        let url = cleanUrl(serverUrl) + "/System/Info/Public"
        return try await get(url: url, authenticated: false)
    }

    // MARK: - Authentication

    func authenticate(serverUrl: String, username: String, password: String) async throws -> AuthResponseDTO {
        let url = cleanUrl(serverUrl) + "/Users/AuthenticateByName"
        let body = AuthRequestDTO(Username: username, Pw: password)

        var request = URLRequest(url: URL(string: url)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Jellyfin requires this header for auth endpoint
        let deviceName = "KidPlayer iPad"
        let deviceId = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        let authHeader = "MediaBrowser Client=\"KidPlayer\", Device=\"\(deviceName)\", DeviceId=\"\(deviceId)\", Version=\"1.0\""
        request.setValue(authHeader, forHTTPHeaderField: "X-Emby-Authorization")

        request.httpBody = try encoder.encode(body)

        logger.info("POST \(url)")
        let (data, response) = try await session.data(for: request)
        try validateResponse(response)
        return try decoder.decode(AuthResponseDTO.self, from: data)
    }

    // MARK: - Libraries

    func getLibraries() async throws -> LibrariesResponseDTO {
        try ensureConfigured()
        let url = "\(baseUrl!)/Users/\(userId!)/Views"
        return try await get(url: url)
    }

    // MARK: - Media Items

    func getItems(
        parentId: String? = nil,
        ids: String? = nil,
        limit: Int = 100,
        startIndex: Int = 0,
        sortBy: String = "SortName",
        sortOrder: String = "Ascending",
        searchTerm: String? = nil,
        includeItemTypes: String = "Movie,Episode,Video"
    ) async throws -> ItemsResponseDTO {
        try ensureConfigured()

        var components = URLComponents(string: "\(baseUrl!)/Users/\(userId!)/Items")!
        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "Limit", value: String(limit)),
            URLQueryItem(name: "StartIndex", value: String(startIndex)),
            URLQueryItem(name: "SortBy", value: sortBy),
            URLQueryItem(name: "SortOrder", value: sortOrder),
            URLQueryItem(name: "IncludeItemTypes", value: includeItemTypes),
            URLQueryItem(name: "Recursive", value: "true"),
            URLQueryItem(name: "Fields", value: "Overview,ImageTags,BackdropImageTags,UserData,DateCreated"),
            URLQueryItem(name: "ImageTypeLimit", value: "1"),
            URLQueryItem(name: "EnableImageTypes", value: "Primary,Backdrop")
        ]

        if let ids {
            queryItems.append(URLQueryItem(name: "Ids", value: ids))
        }
        if let parentId {
            queryItems.append(URLQueryItem(name: "ParentId", value: parentId))
        }
        if let searchTerm, !searchTerm.isEmpty {
            queryItems.append(URLQueryItem(name: "SearchTerm", value: searchTerm))
        }

        components.queryItems = queryItems
        return try await get(url: components.url!.absoluteString)
    }

    func getLatestItems(limit: Int = 20) async throws -> [MediaItemDTO] {
        try ensureConfigured()
        let url = "\(baseUrl!)/Users/\(userId!)/Items/Latest?Limit=\(limit)&Fields=Overview,ImageTags,BackdropImageTags,UserData,DateCreated&IncludeItemTypes=Movie,Episode,Video"
        return try await get(url: url)
    }

    // MARK: - Playback Reporting

    func reportPlaybackStarted(_ info: PlaybackStartDTO) async throws {
        try ensureConfigured()
        let url = "\(baseUrl!)/Sessions/Playing"
        try await post(url: url, body: info)
    }

    func reportPlaybackProgress(_ info: PlaybackProgressDTO) async throws {
        try ensureConfigured()
        let url = "\(baseUrl!)/Sessions/Playing/Progress"
        try await post(url: url, body: info)
    }

    func reportPlaybackStopped(_ info: PlaybackStopDTO) async throws {
        try ensureConfigured()
        let url = "\(baseUrl!)/Sessions/Playing/Stopped"
        try await post(url: url, body: info)
    }

    // MARK: - Downloads

    func streamingUrl(itemId: String) -> String? {
        guard let baseUrl, let authToken else { return nil }
        return "\(baseUrl)/Videos/\(itemId)/stream?Static=true&api_key=\(authToken)"
    }

    func downloadUrl(itemId: String) -> String? {
        guard let baseUrl, let authToken else { return nil }
        return "\(baseUrl)/Items/\(itemId)/Download?api_key=\(authToken)"
    }

    // MARK: - Private Helpers

    private func get<T: Decodable>(url: String, authenticated: Bool = true) async throws -> T {
        var request = URLRequest(url: URL(string: url)!)
        request.httpMethod = "GET"
        if authenticated, let authToken {
            request.setValue(authToken, forHTTPHeaderField: "X-Emby-Token")
        }

        logger.info("GET \(url)")
        let (data, response) = try await session.data(for: request)
        try validateResponse(response)
        return try decoder.decode(T.self, from: data)
    }

    private func post<T: Encodable>(url: String, body: T) async throws {
        var request = URLRequest(url: URL(string: url)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let authToken {
            request.setValue(authToken, forHTTPHeaderField: "X-Emby-Token")
        }
        request.httpBody = try encoder.encode(body)

        logger.info("POST \(url)")
        let (_, response) = try await session.data(for: request)
        try validateResponse(response)
    }

    private func ensureConfigured() throws {
        guard isConfigured else {
            throw APIError.notConfigured
        }
    }

    private func validateResponse(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        switch httpResponse.statusCode {
        case 200..<300:
            return
        case 401:
            throw APIError.unauthorized
        case 404:
            throw APIError.notFound
        case 500..<600:
            throw APIError.serverError(httpResponse.statusCode)
        default:
            throw APIError.httpError(httpResponse.statusCode)
        }
    }

    private func cleanUrl(_ url: String) -> String {
        url.hasSuffix("/") ? String(url.dropLast()) : url
    }
}

// MARK: - API Errors

enum APIError: LocalizedError {
    case notConfigured
    case invalidResponse
    case unauthorized
    case notFound
    case serverError(Int)
    case httpError(Int)
    case networkUnavailable

    var errorDescription: String? {
        switch self {
        case .notConfigured: "Server not configured"
        case .invalidResponse: "Invalid response from server"
        case .unauthorized: "Authentication failed"
        case .notFound: "Resource not found"
        case .serverError(let code): "Server error (\(code))"
        case .httpError(let code): "HTTP error (\(code))"
        case .networkUnavailable: "Network unavailable"
        }
    }
}
