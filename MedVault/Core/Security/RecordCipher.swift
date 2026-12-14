import CryptoKit
import Foundation

/// Authenticated encryption for stored health data.
protocol RecordCiphering: Sendable {
    /// Encrypts `plaintext`. `associatedData` is authenticated but not encrypted; pass the
    /// owning object's ID so a ciphertext cannot be moved onto a different record.
    func seal(_ plaintext: Data, associatedData: Data) throws -> Data
    /// Decrypts and verifies. Throws `AppError.integrityCheckFailed` if the data or the
    /// associated data was altered.
    func open(_ ciphertext: Data, associatedData: Data) throws -> Data
}

/// AES-256-GCM cipher.
///
/// - H-TS-03 Encryption at rest — 45 CFR 164.312(a)(2)(iv) "a mechanism to encrypt and decrypt
///   electronic protected health information" (eCFR 2026-12-08).
/// - H-TS-06 Integrity — 45 CFR 164.312(c)(2) "mechanisms to corroborate that electronic protected
///   health information has not been altered or destroyed in an unauthorized manner". The GCM
///   authentication tag fails on any modified byte.
struct AESGCMRecordCipher: RecordCiphering {
    private let keyStore: KeyStoring

    init(keyStore: KeyStoring) {
        self.keyStore = keyStore
    }

    func seal(_ plaintext: Data, associatedData: Data) throws -> Data {
        let key = try keyStore.loadOrCreateKey()
        do {
            let box = try AES.GCM.seal(plaintext, using: key, authenticating: associatedData)
            guard let combined = box.combined else { throw AppError.encryption }
            return combined
        } catch let error as AppError {
            throw error
        } catch {
            throw AppError.encryption
        }
    }

    func open(_ ciphertext: Data, associatedData: Data) throws -> Data {
        let key = try keyStore.loadOrCreateKey()
        do {
            let box = try AES.GCM.SealedBox(combined: ciphertext)
            return try AES.GCM.open(box, using: key, authenticating: associatedData)
        } catch {
            // Malformed boxes and tag mismatches are both treated as tampering.
            throw AppError.integrityCheckFailed
        }
    }
}
