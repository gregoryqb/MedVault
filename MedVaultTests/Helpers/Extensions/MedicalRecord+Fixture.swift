import Foundation
import SwiftData
@testable import MedVault

extension MedicalRecord {
    static func fixture(
        id: UUID = UUID(),
        type: RecordType = .visit,
        title: String = "Annual physical",
        date: Date = Date(timeIntervalSince1970: 1_780_000_000),
        provider: String = "Dr. Rivera, Oak Clinic",
        notes: String = "Blood pressure 118/76."
    ) -> MedicalRecord {
        MedicalRecord(id: id, type: type, title: title, date: date, provider: provider, notes: notes,
                      createdAt: date, updatedAt: date)
    }
}

/// A full persistence stack backed by an in-memory store and key, with the real cipher.
@MainActor
struct TestStack {
    let container: ModelContainer
    let keyStore: InMemoryKeyStore
    let cipher: AESGCMRecordCipher
    let recordDataSource: RecordLocalDataSource
    let audit: AuditRepository
    let records: RecordsRepository

    init(now: @escaping () -> Date = Date.init) throws {
        container = try PersistenceManager.makeContainer(inMemory: true)
        keyStore = InMemoryKeyStore()
        cipher = AESGCMRecordCipher(keyStore: keyStore)
        recordDataSource = RecordLocalDataSource(context: container.mainContext)
        audit = AuditRepository(dataSource: AuditLocalDataSource(context: container.mainContext), cipher: cipher)
        records = RecordsRepository(dataSource: recordDataSource, cipher: cipher, audit: audit, now: now)
    }
}
