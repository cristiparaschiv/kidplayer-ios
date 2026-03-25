import Foundation
import CryptoKit
import os

/// Manages parent PIN hashing and verification.
/// Uses SHA-256 with random salt, matching the Android implementation.
final class PinManager {
    private let keychain: KeychainManager
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "PIN")

    init(keychain: KeychainManager) {
        self.keychain = keychain
    }

    /// Hash a PIN with a random 16-byte salt. Stores as "base64(salt):base64(hash)".
    func setPin(_ pin: String) {
        guard isValidPin(pin) else {
            logger.error("Invalid PIN format")
            return
        }

        let salt = generateSalt()
        let hash = hashPin(pin, salt: salt)
        let saltBase64 = salt.base64EncodedString()
        let hashBase64 = hash.base64EncodedString()
        keychain.parentPin = "\(saltBase64):\(hashBase64)"
    }

    /// Verify a PIN using constant-time comparison to prevent timing attacks.
    func verifyPin(_ pin: String) -> PinVerificationResult {
        guard let stored = keychain.parentPin else { return .notSet }
        guard isValidPin(pin) else { return .failure }

        let parts = stored.split(separator: ":")
        guard parts.count == 2,
              let salt = Data(base64Encoded: String(parts[0])) else {
            return .failure
        }

        let inputHash = hashPin(pin, salt: salt)
        let storedHash = Data(base64Encoded: String(parts[1])) ?? Data()

        // Constant-time comparison
        guard inputHash.count == storedHash.count else { return .failure }
        var result: UInt8 = 0
        for (a, b) in zip(inputHash, storedHash) {
            result |= a ^ b
        }
        return result == 0 ? .success : .failure
    }

    var isPinSet: Bool {
        keychain.parentPin != nil
    }

    func clearPin() {
        keychain.parentPin = nil
    }

    // MARK: - Private

    private func isValidPin(_ pin: String) -> Bool {
        pin.count == 4 && pin.allSatisfy(\.isNumber)
    }

    private func generateSalt() -> Data {
        var salt = Data(count: 16)
        _ = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        return salt
    }

    private func hashPin(_ pin: String, salt: Data) -> Data {
        var data = salt
        data.append(Data(pin.utf8))
        let digest = SHA256.hash(data: data)
        return Data(digest)
    }
}
