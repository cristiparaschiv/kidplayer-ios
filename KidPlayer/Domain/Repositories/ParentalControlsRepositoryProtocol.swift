import Foundation

protocol ParentalControlsRepositoryProtocol {
    /// Get current parental controls configuration
    func getParentalControls() async -> ParentalControls

    /// Set or update the parent PIN
    func setPin(_ pin: String) async

    /// Verify a PIN attempt
    func verifyPin(_ pin: String) async -> PinVerificationResult

    /// Check if a PIN is set
    func isPinSet() async -> Bool

    /// Get screen time configuration
    func getScreenTimeConfig() async -> ScreenTimeConfig

    /// Update screen time configuration
    func updateScreenTimeConfig(_ config: ScreenTimeConfig) async

    /// Get access schedule
    func getAccessSchedule() async -> AccessSchedule?

    /// Update access schedule
    func updateAccessSchedule(_ schedule: AccessSchedule) async

    /// Check if access is currently allowed
    func checkAccessRestriction() async -> AccessRestriction
}
