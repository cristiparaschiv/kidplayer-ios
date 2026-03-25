import Foundation
import SwiftData

/// Central dependency container for the app.
/// Creates and owns all shared services, providing them to ViewModels and views.
@Observable
final class DependencyContainer {
    // MARK: - Core Services
    let keychain: KeychainManager
    let networkMonitor: NetworkMonitor
    let apiClient: JellyfinAPIClient

    // MARK: - Managers
    let pinManager: PinManager
    let screenTimeManager: ScreenTimeManager
    let downloadManager: VideoDownloadManager

    // MARK: - Repositories
    let jellyfinRepository: JellyfinRepositoryProtocol
    let parentalControlsRepository: ParentalControlsRepositoryProtocol

    init(modelContext: ModelContext) {
        // Core services
        self.keychain = KeychainManager()
        self.networkMonitor = NetworkMonitor()
        self.apiClient = JellyfinAPIClient()

        // Managers
        self.pinManager = PinManager(keychain: keychain)
        self.screenTimeManager = ScreenTimeManager(keychain: keychain)
        self.downloadManager = VideoDownloadManager(keychain: keychain, modelContext: modelContext)

        // Repositories
        self.jellyfinRepository = JellyfinRepositoryImpl(
            apiClient: apiClient,
            keychain: keychain,
            networkMonitor: networkMonitor,
            modelContext: modelContext
        )

        self.parentalControlsRepository = ParentalControlsRepositoryImpl(
            pinManager: pinManager,
            screenTimeManager: screenTimeManager,
            keychain: keychain
        )
    }
}
