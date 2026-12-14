import CryptoKit
import XCTest
@testable import MedVault

/// H-TS-03 (encryption at rest) and H-TS-06 (integrity).
final class RecordCipherTests: XCTestCase {
    private let aad = Data("record:123".utf8)

    func test_sealThenOpen_returnsOriginalPlaintext() throws {
        let cipher = AESGCMRecordCipher(keyStore: InMemoryKeyStore())
        let plaintext = Data("Penicillin allergy".utf8)

        let sealed = try cipher.seal(plaintext, associatedData: aad)

        XCTAssertEqual(try cipher.open(sealed, associatedData: aad), plaintext)
    }

    func test_seal_producesCiphertextWithoutPlaintextBytes() throws {
        let cipher = AESGCMRecordCipher(keyStore: InMemoryKeyStore())
        let plaintext = Data("Penicillin allergy".utf8)

        let sealed = try cipher.seal(plaintext, associatedData: aad)

        XCTAssertNil(sealed.range(of: plaintext))
        XCTAssertEqual(sealed.count, plaintext.count + 12 + 16, "nonce + ciphertext + tag")
    }

    func test_seal_usesFreshNonceEachTime() throws {
        let cipher = AESGCMRecordCipher(keyStore: InMemoryKeyStore())
        let plaintext = Data("same".utf8)

        XCTAssertNotEqual(try cipher.seal(plaintext, associatedData: aad), try cipher.seal(plaintext, associatedData: aad))
    }

    func test_open_withFlippedByte_throwsIntegrityCheckFailed() throws {
        let cipher = AESGCMRecordCipher(keyStore: InMemoryKeyStore())
        var sealed = try cipher.seal(Data("Lab result".utf8), associatedData: aad)
        sealed[sealed.count - 20] ^= 0x01

        XCTAssertThrowsError(try cipher.open(sealed, associatedData: aad)) { error in
            XCTAssertEqual(error as? AppError, .integrityCheckFailed)
        }
    }

    func test_open_withDifferentAssociatedData_throwsIntegrityCheckFailed() throws {
        let cipher = AESGCMRecordCipher(keyStore: InMemoryKeyStore())
        let sealed = try cipher.seal(Data("Lab result".utf8), associatedData: aad)

        XCTAssertThrowsError(try cipher.open(sealed, associatedData: Data("record:456".utf8))) { error in
            XCTAssertEqual(error as? AppError, .integrityCheckFailed)
        }
    }

    func test_open_afterKeyDeleted_cannotDecryptOldData() throws {
        let keyStore = InMemoryKeyStore()
        let cipher = AESGCMRecordCipher(keyStore: keyStore)
        let sealed = try cipher.seal(Data("Lab result".utf8), associatedData: aad)

        try keyStore.deleteKey()

        XCTAssertThrowsError(try cipher.open(sealed, associatedData: aad)) { error in
            XCTAssertEqual(error as? AppError, .integrityCheckFailed)
        }
    }
}

/// Exercises the real Keychain in the simulator's app sandbox, with a test-only service name.
final class KeychainKeyStoreTests: XCTestCase {
    private var store: KeychainKeyStore!
    private var service = ""

    override func setUpWithError() throws {
        service = "com.medvault.tests.\(UUID().uuidString)"
        store = KeychainKeyStore(service: service, account: "test-key")
    }

    override func tearDownWithError() throws {
        try store.deleteKey()
    }

    func test_loadOrCreateKey_returnsSameKeyOnSecondCall() throws {
        let first = try store.loadOrCreateKey()
        let second = try store.loadOrCreateKey()

        XCTAssertEqual(first.withUnsafeBytes { Data($0) }, second.withUnsafeBytes { Data($0) })
        XCTAssertEqual(first.bitCount, 256)
    }

    func test_deleteKey_thenLoad_createsDifferentKey() throws {
        let first = try store.loadOrCreateKey()
        try store.deleteKey()
        let second = try store.loadOrCreateKey()

        XCTAssertNotEqual(first.withUnsafeBytes { Data($0) }, second.withUnsafeBytes { Data($0) })
    }

    func test_storedKey_isThisDeviceOnlyAndNotSynchronizable() throws {
        _ = try store.loadOrCreateKey()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        XCTAssertEqual(SecItemCopyMatching(query as CFDictionary, &result), errSecSuccess)
        let attributes = try XCTUnwrap(result as? [String: Any])

        XCTAssertEqual(attributes[kSecAttrAccessible as String] as? String,
                       kSecAttrAccessibleWhenUnlockedThisDeviceOnly as String)
        XCTAssertEqual((attributes[kSecAttrSynchronizable as String] as? NSNumber)?.boolValue ?? false, false)
    }
}
