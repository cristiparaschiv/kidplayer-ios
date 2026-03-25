import Foundation
import Security
import os

/// Manages secure storage of sensitive data in the iOS Keychain.
/// Replaces Android's EncryptedSharedPreferences.
final class KeychainManager {
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Keychain")

    private enum Keys {
        static let serverUrl = "kid_player_server_url"
        static let authToken = "kid_player_auth_token"
        static let userId = "kid_player_user_id"
        static let username = "kid_player_username"
        static let parentPin = "kid_player_parent_pin"
        static let autoplayEnabled = "kid_player_autoplay_enabled"
        static let screenTimeEnabled = "kid_player_screen_time_enabled"
        static let screenTimeDailyLimit = "kid_player_screen_time_daily_limit"
        static let screenTimeUsedToday = "kid_player_screen_time_used_today"
        static let screenTimeLastReset = "kid_player_screen_time_last_reset"
        static let scheduleEnabled = "kid_player_schedule_enabled"
        static let scheduleStartTime = "kid_player_schedule_start_time"
        static let scheduleEndTime = "kid_player_schedule_end_time"
        static let scheduleAllowedDays = "kid_player_schedule_allowed_days"
        static let appLanguage = "kid_player_app_language"
    }

    // MARK: - Server Configuration

    var serverUrl: String? {
        get { getString(Keys.serverUrl) }
        set { setString(newValue, forKey: Keys.serverUrl) }
    }

    var authToken: String? {
        get { getString(Keys.authToken) }
        set { setString(newValue, forKey: Keys.authToken) }
    }

    var userId: String? {
        get { getString(Keys.userId) }
        set { setString(newValue, forKey: Keys.userId) }
    }

    var username: String? {
        get { getString(Keys.username) }
        set { setString(newValue, forKey: Keys.username) }
    }

    var isServerConfigured: Bool {
        serverUrl != nil && authToken != nil && userId != nil
    }

    func getServerConfig() -> JellyfinServer? {
        guard let url = serverUrl, let token = authToken,
              let id = userId, let name = username else { return nil }
        return JellyfinServer(url: url, username: name, userId: id, authToken: token)
    }

    func saveServerConfig(_ server: JellyfinServer) {
        serverUrl = server.url
        authToken = server.authToken
        userId = server.userId
        username = server.username
    }

    func clearServerConfig() {
        serverUrl = nil
        authToken = nil
        userId = nil
        username = nil
    }

    // MARK: - Parent PIN

    var parentPin: String? {
        get { getString(Keys.parentPin) }
        set { setString(newValue, forKey: Keys.parentPin) }
    }

    // MARK: - Autoplay

    var autoplayEnabled: Bool {
        get { getBool(Keys.autoplayEnabled) ?? true }
        set { setBool(newValue, forKey: Keys.autoplayEnabled) }
    }

    // MARK: - Screen Time

    var screenTimeEnabled: Bool {
        get { getBool(Keys.screenTimeEnabled) ?? false }
        set { setBool(newValue, forKey: Keys.screenTimeEnabled) }
    }

    var screenTimeDailyLimit: Int {
        get { getInt(Keys.screenTimeDailyLimit) ?? 60 }
        set { setInt(newValue, forKey: Keys.screenTimeDailyLimit) }
    }

    var screenTimeUsedToday: Int {
        get { getInt(Keys.screenTimeUsedToday) ?? 0 }
        set { setInt(newValue, forKey: Keys.screenTimeUsedToday) }
    }

    var screenTimeLastReset: String {
        get { getString(Keys.screenTimeLastReset) ?? "" }
        set { setString(newValue, forKey: Keys.screenTimeLastReset) }
    }

    func getScreenTimeConfig() -> ScreenTimeConfig {
        ScreenTimeConfig(
            isEnabled: screenTimeEnabled,
            dailyLimitMinutes: screenTimeDailyLimit,
            usedTodayMinutes: screenTimeUsedToday,
            lastResetDate: screenTimeLastReset
        )
    }

    func saveScreenTimeConfig(_ config: ScreenTimeConfig) {
        screenTimeEnabled = config.isEnabled
        screenTimeDailyLimit = config.dailyLimitMinutes
        screenTimeUsedToday = config.usedTodayMinutes
        screenTimeLastReset = config.lastResetDate
    }

    // MARK: - Access Schedule

    var scheduleEnabled: Bool {
        get { getBool(Keys.scheduleEnabled) ?? false }
        set { setBool(newValue, forKey: Keys.scheduleEnabled) }
    }

    var scheduleStartTime: String {
        get { getString(Keys.scheduleStartTime) ?? "09:00" }
        set { setString(newValue, forKey: Keys.scheduleStartTime) }
    }

    var scheduleEndTime: String {
        get { getString(Keys.scheduleEndTime) ?? "19:00" }
        set { setString(newValue, forKey: Keys.scheduleEndTime) }
    }

    var scheduleAllowedDays: Set<AppDayOfWeek> {
        get {
            guard let raw = getString(Keys.scheduleAllowedDays) else {
                return Set(AppDayOfWeek.allCases)
            }
            let days = raw.split(separator: ",").compactMap { AppDayOfWeek(rawValue: String($0)) }
            return Set(days)
        }
        set {
            let raw = newValue.map(\.rawValue).joined(separator: ",")
            setString(raw, forKey: Keys.scheduleAllowedDays)
        }
    }

    func getAccessSchedule() -> AccessSchedule {
        AccessSchedule(
            isEnabled: scheduleEnabled,
            startTime: scheduleStartTime,
            endTime: scheduleEndTime,
            allowedDays: scheduleAllowedDays
        )
    }

    func saveAccessSchedule(_ schedule: AccessSchedule) {
        scheduleEnabled = schedule.isEnabled
        scheduleStartTime = schedule.startTime
        scheduleEndTime = schedule.endTime
        scheduleAllowedDays = schedule.allowedDays
    }

    // MARK: - Language

    var appLanguage: String {
        get { getString(Keys.appLanguage) ?? "en" }
        set { setString(newValue, forKey: Keys.appLanguage) }
    }

    // MARK: - Clear All

    func clearAll() {
        clearServerConfig()
        parentPin = nil
        let allKeys = [
            Keys.autoplayEnabled, Keys.screenTimeEnabled, Keys.screenTimeDailyLimit,
            Keys.screenTimeUsedToday, Keys.screenTimeLastReset, Keys.scheduleEnabled,
            Keys.scheduleStartTime, Keys.scheduleEndTime, Keys.scheduleAllowedDays,
            Keys.appLanguage
        ]
        allKeys.forEach { delete(key: $0) }
    }

    // MARK: - Keychain Operations

    private func setString(_ value: String?, forKey key: String) {
        if let value {
            save(data: Data(value.utf8), forKey: key)
        } else {
            delete(key: key)
        }
    }

    private func getString(_ key: String) -> String? {
        guard let data = load(key: key) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func setBool(_ value: Bool, forKey key: String) {
        setString(value ? "1" : "0", forKey: key)
    }

    private func getBool(_ key: String) -> Bool? {
        guard let str = getString(key) else { return nil }
        return str == "1"
    }

    private func setInt(_ value: Int, forKey key: String) {
        setString(String(value), forKey: key)
    }

    private func getInt(_ key: String) -> Int? {
        guard let str = getString(key) else { return nil }
        return Int(str)
    }

    private func save(data: Data, forKey key: String) {
        delete(key: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecAttrService as String: "com.kidplayer.app",
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
            logger.error("Keychain save failed for \(key): \(status)")
        }
    }

    private func load(key: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecAttrService as String: "com.kidplayer.app",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecSuccess {
            return result as? Data
        }
        return nil
    }

    private func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecAttrService as String: "com.kidplayer.app"
        ]
        SecItemDelete(query as CFDictionary)
    }
}
