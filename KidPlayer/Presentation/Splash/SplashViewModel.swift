import Foundation
import os

enum SplashNavigationResult {
    case navigateToHome
    case navigateToSetup
}

@Observable
final class SplashViewModel {
    private let repository: JellyfinRepositoryProtocol
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Splash")

    var isValidating = false
    var errorMessage: String?

    init(repository: JellyfinRepositoryProtocol) {
        self.repository = repository
    }

    /// Validate the stored session. Returns navigation destination.
    func validateSession() async -> SplashNavigationResult {
        // Check if server is configured at all
        guard let _ = await repository.getServerConfig() else {
            logger.info("No server configured, navigating to setup")
            return .navigateToSetup
        }

        // Server is configured, try to validate the session
        isValidating = true
        defer { isValidating = false }

        let isValid = await repository.validateSession()

        if isValid {
            logger.info("Session valid, navigating to home")
            return .navigateToHome
        } else {
            // Session expired but server was configured - still go home for offline mode
            logger.info("Session invalid, navigating to home in offline mode")
            return .navigateToHome
        }
    }
}
