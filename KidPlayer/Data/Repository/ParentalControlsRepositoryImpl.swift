import Foundation

final class ParentalControlsRepositoryImpl: ParentalControlsRepositoryProtocol {
    private let pinManager: PinManager
    private let screenTimeManager: ScreenTimeManager
    private let keychain: KeychainManager

    init(pinManager: PinManager, screenTimeManager: ScreenTimeManager, keychain: KeychainManager) {
        self.pinManager = pinManager
        self.screenTimeManager = screenTimeManager
        self.keychain = keychain
    }

    func getParentalControls() async -> ParentalControls {
        ParentalControls(
            isPinSet: pinManager.isPinSet,
            screenTimeConfig: screenTimeManager.config,
            accessSchedule: keychain.getAccessSchedule(),
            contentFiltering: ContentFiltering(isEnabled: false, ageRating: .all)
        )
    }

    func setPin(_ pin: String) async {
        pinManager.setPin(pin)
    }

    func verifyPin(_ pin: String) async -> PinVerificationResult {
        pinManager.verifyPin(pin)
    }

    func isPinSet() async -> Bool {
        pinManager.isPinSet
    }

    func getScreenTimeConfig() async -> ScreenTimeConfig {
        screenTimeManager.config
    }

    func updateScreenTimeConfig(_ config: ScreenTimeConfig) async {
        screenTimeManager.updateConfig(config)
    }

    func getAccessSchedule() async -> AccessSchedule? {
        keychain.getAccessSchedule()
    }

    func updateAccessSchedule(_ schedule: AccessSchedule) async {
        keychain.saveAccessSchedule(schedule)
    }

    func checkAccessRestriction() async -> AccessRestriction {
        // Check screen time first
        if screenTimeManager.isLimitReached {
            return .timeLimitReached
        }

        // Check access schedule
        let schedule = keychain.getAccessSchedule()
        if schedule.isEnabled && !schedule.isCurrentTimeAllowed() {
            return .outsideSchedule
        }

        return .allowed
    }
}
