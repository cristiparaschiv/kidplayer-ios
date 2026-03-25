import Foundation
import os

@Observable
final class SetupViewModel {
    private let repository: JellyfinRepositoryProtocol
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Setup")

    // Form fields
    var serverUrl = ""
    var username = ""
    var password = ""
    var passwordVisible = false

    // State
    var isLoading = false
    var connectionSuccess = false
    var isAuthenticated = false
    var isOfflineMode = false
    var errorMessage: String?
    var successMessage: String?

    var canTestConnection: Bool {
        !serverUrl.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    var canAuthenticate: Bool {
        !serverUrl.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !password.isEmpty &&
        !isLoading
    }

    init(repository: JellyfinRepositoryProtocol) {
        self.repository = repository
    }

    // MARK: - Actions

    func testConnection() {
        guard canTestConnection else { return }
        let url = normalizeUrl(serverUrl)

        Task { @MainActor in
            isLoading = true
            errorMessage = nil
            successMessage = nil
            connectionSuccess = false

            do {
                let serverInfo = try await repository.connectToServer(url: url)
                connectionSuccess = true
                successMessage = "Connected to \(serverInfo.serverName) (v\(serverInfo.version))"
                logger.info("Connection test successful: \(serverInfo.serverName)")
            } catch {
                connectionSuccess = false
                errorMessage = "Cannot connect to server. Please check the URL and try again."
                logger.error("Connection test failed: \(error.localizedDescription)")
            }

            isLoading = false
        }
    }

    func authenticate() {
        guard canAuthenticate else { return }
        let url = normalizeUrl(serverUrl)
        let user = username.trimmingCharacters(in: .whitespacesAndNewlines)

        Task { @MainActor in
            isLoading = true
            errorMessage = nil
            successMessage = nil

            do {
                // First test connectivity
                _ = try await repository.connectToServer(url: url)
                connectionSuccess = true

                // Then authenticate
                let server = try await repository.authenticate(
                    serverUrl: url,
                    username: user,
                    password: password
                )
                logger.info("Authentication successful for \(server.username)")
                isAuthenticated = true
            } catch let error as APIError {
                switch error {
                case .unauthorized:
                    errorMessage = "Invalid username or password. Please try again."
                case .networkUnavailable:
                    errorMessage = "No network connection. Please check your internet and try again."
                default:
                    errorMessage = "Unable to connect to server. Please check the URL and try again."
                }
                logger.error("Authentication failed: \(error.localizedDescription)")
            } catch {
                errorMessage = "An unexpected error occurred. Please try again."
                logger.error("Authentication error: \(error.localizedDescription)")
            }

            isLoading = false
        }
    }

    func enableOfflineMode() {
        isOfflineMode = true
        logger.info("Offline mode enabled")
    }

    func clearError() {
        errorMessage = nil
    }

    func clearSuccess() {
        successMessage = nil
    }

    // MARK: - Private

    private func normalizeUrl(_ url: String) -> String {
        var normalized = url.trimmingCharacters(in: .whitespacesAndNewlines)

        // Add https:// if no scheme provided
        if !normalized.lowercased().hasPrefix("http://") && !normalized.lowercased().hasPrefix("https://") {
            normalized = "https://" + normalized
        }

        // Remove trailing slash
        if normalized.hasSuffix("/") {
            normalized = String(normalized.dropLast())
        }

        return normalized
    }
}
