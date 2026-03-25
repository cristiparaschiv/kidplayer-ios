import Foundation
import os

@Observable
final class SettingsViewModel {
    private let parentalControlsRepo: ParentalControlsRepositoryProtocol
    private let keychain: KeychainManager
    private let pinManager: PinManager
    private let screenTimeManager: ScreenTimeManager
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Settings")

    // Authentication
    var isAuthenticated = false
    var showPinDialog = false
    var pinDialogMode: PinDialogMode = .verify
    var pinError: String?

    // Parental controls state
    var screenTimeEnabled = false
    var dailyLimitMinutes = 60
    var usedTodayMinutes = 0
    var autoplayEnabled = true

    // Access schedule
    var scheduleEnabled = false
    var scheduleStartTime = Date()
    var scheduleEndTime = Date()
    var allowedDays: Set<AppDayOfWeek> = Set(AppDayOfWeek.allCases)

    // Server info
    var serverUrl: String?
    var username: String?

    // Logout
    var showLogoutConfirmation = false
    var shouldNavigateToSetup = false

    init(
        parentalControlsRepo: ParentalControlsRepositoryProtocol,
        keychain: KeychainManager,
        pinManager: PinManager,
        screenTimeManager: ScreenTimeManager
    ) {
        self.parentalControlsRepo = parentalControlsRepo
        self.keychain = keychain
        self.pinManager = pinManager
        self.screenTimeManager = screenTimeManager
    }

    // MARK: - Load

    func load() {
        serverUrl = keychain.serverUrl
        username = keychain.username
        autoplayEnabled = keychain.autoplayEnabled

        // Reload config from keychain to get latest persisted values
        let freshConfig = keychain.getScreenTimeConfig()
        screenTimeEnabled = freshConfig.isEnabled
        dailyLimitMinutes = freshConfig.dailyLimitMinutes
        usedTodayMinutes = screenTimeManager.getCurrentActiveMinutes()

        let schedule = keychain.getAccessSchedule()
        scheduleEnabled = schedule.isEnabled
        allowedDays = schedule.allowedDays

        // Parse schedule times
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        scheduleStartTime = formatter.date(from: schedule.startTime) ?? Date()
        scheduleEndTime = formatter.date(from: schedule.endTime) ?? Date()

        // Show PIN dialog
        if pinManager.isPinSet {
            pinDialogMode = .verify
        } else {
            pinDialogMode = .setup
        }
        showPinDialog = true
    }

    // MARK: - PIN

    func handlePinEntered(_ pin: String) {
        switch pinDialogMode {
        case .setup:
            pinManager.setPin(pin)
            isAuthenticated = true
            showPinDialog = false
            pinError = nil
            logger.info("PIN set successfully")

        case .verify:
            let result = pinManager.verifyPin(pin)
            if result == .success {
                isAuthenticated = true
                showPinDialog = false
                pinError = nil
            } else {
                pinError = "Incorrect PIN. Please try again."
            }

        case .change:
            // First verify old PIN
            let result = pinManager.verifyPin(pin)
            if result == .success {
                // Old PIN verified, switch to setup mode for new PIN
                pinDialogMode = .setup
                pinError = nil
            } else {
                pinError = "Incorrect current PIN."
            }
        }
    }

    func dismissPinDialog() {
        showPinDialog = false
        if !isAuthenticated {
            // If not authenticated, navigate back
        }
    }

    func showChangePinDialog() {
        pinDialogMode = .change
        pinError = nil
        showPinDialog = true
    }

    // MARK: - Screen Time

    func updateScreenTimeEnabled(_ enabled: Bool) {
        screenTimeEnabled = enabled
        var config = screenTimeManager.config
        config.isEnabled = enabled
        screenTimeManager.updateConfig(config)
    }

    func updateDailyLimit(_ minutes: Int) {
        dailyLimitMinutes = minutes
        var config = screenTimeManager.config
        config.dailyLimitMinutes = minutes
        screenTimeManager.updateConfig(config)
    }

    func resetUsedTime() {
        screenTimeManager.resetUsedTime()
        usedTodayMinutes = 0
    }

    // MARK: - Access Schedule

    func updateScheduleEnabled(_ enabled: Bool) {
        scheduleEnabled = enabled
        saveSchedule()
    }

    func updateStartTime(_ time: Date) {
        scheduleStartTime = time
        saveSchedule()
    }

    func updateEndTime(_ time: Date) {
        scheduleEndTime = time
        saveSchedule()
    }

    func toggleDay(_ day: AppDayOfWeek) {
        if allowedDays.contains(day) {
            allowedDays.remove(day)
        } else {
            allowedDays.insert(day)
        }
        saveSchedule()
    }

    private func saveSchedule() {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let schedule = AccessSchedule(
            isEnabled: scheduleEnabled,
            startTime: formatter.string(from: scheduleStartTime),
            endTime: formatter.string(from: scheduleEndTime),
            allowedDays: allowedDays
        )
        keychain.saveAccessSchedule(schedule)
    }

    // MARK: - Autoplay

    func updateAutoplay(_ enabled: Bool) {
        autoplayEnabled = enabled
        keychain.autoplayEnabled = enabled
    }

    // MARK: - Logout

    func logout() {
        showLogoutConfirmation = true
    }

    func confirmLogout() {
        keychain.clearServerConfig()
        shouldNavigateToSetup = true
        showLogoutConfirmation = false
    }
}
