import Foundation
import os

/// Tracks and enforces daily screen time limits.
/// Accumulates seconds across sessions with sub-minute carry-over,
/// matching the Android implementation.
@Observable
final class ScreenTimeManager {
    private let keychain: KeychainManager
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "ScreenTime")

    private var trackingStartDate: Date?
    private var accumulatedSeconds: Int64 = 0

    private(set) var config: ScreenTimeConfig

    init(keychain: KeychainManager) {
        self.keychain = keychain
        self.config = keychain.getScreenTimeConfig()
        resetIfNewDay()
    }

    // MARK: - Tracking

    func startTracking() {
        guard config.isEnabled else { return }
        resetIfNewDay()
        trackingStartDate = Date()
        logger.info("Screen time tracking started")
    }

    func stopTracking() {
        guard let start = trackingStartDate else { return }
        trackingStartDate = nil

        let elapsed = Int64(Date().timeIntervalSince(start))
        accumulatedSeconds += elapsed

        // Always convert accumulated seconds to minutes (carry over remainder)
        let minutes = Int(accumulatedSeconds / 60)
        accumulatedSeconds %= 60

        if minutes > 0 {
            config.usedTodayMinutes += minutes
        }

        // Always persist (even if 0 new minutes, to save the state)
        keychain.saveScreenTimeConfig(config)
        logger.info("Stopped tracking. Added \(minutes) min. Total: \(self.config.usedTodayMinutes) min, carry: \(self.accumulatedSeconds)s")
    }

    /// Get total active minutes including current session
    func getCurrentActiveMinutes() -> Int {
        var total = config.usedTodayMinutes
        if let start = trackingStartDate {
            let sessionSeconds = Int64(Date().timeIntervalSince(start))
            total += Int((accumulatedSeconds + sessionSeconds) / 60)
        }
        return total
    }

    var isLimitReached: Bool {
        guard config.isEnabled else { return false }
        return getCurrentActiveMinutes() >= config.dailyLimitMinutes
    }

    var remainingMinutes: Int {
        guard config.isEnabled else { return Int.max }
        return max(0, config.dailyLimitMinutes - getCurrentActiveMinutes())
    }

    // MARK: - Configuration

    func updateConfig(_ newConfig: ScreenTimeConfig) {
        config = newConfig
        keychain.saveScreenTimeConfig(newConfig)
    }

    func addMinutes(_ minutes: Int) {
        config.dailyLimitMinutes += minutes
        keychain.saveScreenTimeConfig(config)
    }

    func resetUsedTime() {
        config.usedTodayMinutes = 0
        accumulatedSeconds = 0
        keychain.saveScreenTimeConfig(config)
    }

    // MARK: - Private

    private func resetIfNewDay() {
        let today = formatDate(Date())
        if config.lastResetDate != today {
            logger.info("New day detected, resetting screen time")
            config.usedTodayMinutes = 0
            config.lastResetDate = today
            accumulatedSeconds = 0
            keychain.saveScreenTimeConfig(config)
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
