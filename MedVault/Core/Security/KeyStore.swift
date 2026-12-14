import CryptoKit
import Foundation
import Security

/// Supplies the 256-bit key that encrypts every record and audit event.
protocol KeyStoring: Sendable {
    /// Returns the existing key, or creates and stores a new one.
    func loadOrCreateKey() throws -> SymmetricKey
    /// Permanently deletes the key. Any data encrypted with it becomes unreadable.
    func deleteKey() throws
}

/// Keychain-backed key store.
///
/// H-TS-03 (45 CFR 164.312(a)(2)(iv), eCFR 2026-12-08): the key is stored with
/// `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, so it is unavailable while the device is
/// locked, is never synced to iCloud Keychain, and never leaves this device in a backup.
struct KeychainKeyStore: KeyStoring {
    private let service: String
    private let account: String

    init(service: String = "com.medvault.app.record-key", account: String = "record-encryption-key-v1") {
        self.service = service
        self.account = account
    }

    func loadOrCreateKey() throws -> SymmetricKey {
        if let existing = try readKey() { return existing }
        let key = SymmetricKey(size: .bits256)
        try store(key)
        return key
    }

    func deleteKey() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw AppError.keyUnavailable
        }
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrSynchronizable as String: false,
        ]
    }

    private func readKey() throws -> SymmetricKey? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        switch status {
        case errSecSuccess:
            guard let data = result as? Data, data.count == 32 else { throw AppError.keyUnavailable }
            return SymmetricKey(data: data)
        case errSecItemNotFound:
            return nil
        default:
            throw AppError.keyUnavailable
        }
    }

    private func store(_ key: SymmetricKey) throws {
        var attributes = baseQuery
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        attributes[kSecValueData as String] = key.withUnsafeBytes { Data($0) }
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw AppError.keyUnavailable }
    }
}

#if DEBUG
/// In-memory key store for unit tests and `-ui-testing` launches. Compiled out of Release.
final class InMemoryKeyStore: KeyStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var key: SymmetricKey?

    init(key: SymmetricKey? = nil) { self.key = key }

    func loadOrCreateKey() throws -> SymmetricKey {
        lock.lock(); defer { lock.unlock() }
        if let key { return key }
        let newKey = SymmetricKey(size: .bits256)
        key = newKey
        return newKey
    }

    func deleteKey() throws {
        lock.lock(); defer { lock.unlock() }
        key = nil
    }
}
#endif
