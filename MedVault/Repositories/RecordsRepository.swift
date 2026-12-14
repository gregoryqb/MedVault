import Foundation

/// Result of loading every record. `unreadableCount` is the number of stored records that failed
/// their integrity check (H-TS-06) and were left out.
struct RecordFetchResult: Equatable {
    var records: [MedicalRecord]
    var unreadableCount: Int
}

@MainActor
protocol RecordsRepositoryProtocol: AnyObject {
    /// All readable records, newest `date` first.
    func fetchAll() async throws -> RecordFetchResult
    /// Loads one record and writes a `recordViewed` audit event.
    func fetch(id: UUID) async throws -> MedicalRecord
    /// Creates or updates a record.
    func save(_ record: MedicalRecord) async throws
    func delete(id: UUID) async throws
    func deleteAll() async throws
}

/// Single source of truth for medical records. Every record is serialized to JSON and sealed with
/// AES-GCM before it reaches SwiftData; the record ID is bound as associated data, so a payload
/// copied onto another record fails verification.
@MainActor
final class RecordsRepository: RecordsRepositoryProtocol {
    private let dataSource: RecordLocalDataSourceProtocol
    private let cipher: RecordCiphering
    private let audit: AuditRepositoryProtocol
    private let now: () -> Date
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(
        dataSource: RecordLocalDataSourceProtocol,
        cipher: RecordCiphering,
        audit: AuditRepositoryProtocol,
        now: @escaping () -> Date = Date.init
    ) {
        self.dataSource = dataSource
        self.cipher = cipher
        self.audit = audit
        self.now = now
    }

    func fetchAll() async throws -> RecordFetchResult {
        let stored = try perform { try dataSource.allRecords() }
        var records: [MedicalRecord] = []
        var unreadable: [UUID] = []
        for item in stored {
            if let record = try? decrypt(item) {
                records.append(record)
            } else {
                unreadable.append(item.id)
            }
        }
        for id in unreadable {
            try? await audit.log(AuditEvent(action: .integrityFailure, recordID: id))
        }
        records.sort { $0.date == $1.date ? $0.updatedAt > $1.updatedAt : $0.date > $1.date }
        return RecordFetchResult(records: records, unreadableCount: unreadable.count)
    }

    func fetch(id: UUID) async throws -> MedicalRecord {
        guard let stored = try perform({ try dataSource.record(id: id) }) else {
            throw AppError.persistence
        }
        let record: MedicalRecord
        do {
            record = try decrypt(stored)
        } catch {
            try? await audit.log(AuditEvent(action: .integrityFailure, recordID: id))
            throw AppError.integrityCheckFailed
        }
        try await audit.log(AuditEvent(action: .recordViewed, recordID: id))
        return record
    }

    func save(_ record: MedicalRecord) async throws {
        let title = record.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            throw AppError.validation(String(localized: "Enter a title for the record."))
        }
        let isNew = try perform { try dataSource.record(id: record.id) } == nil
        var toStore = record
        toStore.title = title
        toStore.updatedAt = now()
        let payload: Data
        do {
            let plaintext = try encoder.encode(toStore)
            payload = try cipher.seal(plaintext, associatedData: Self.associatedData(for: record.id))
        } catch let error as AppError {
            throw error
        } catch {
            throw AppError.encryption
        }
        try perform { try dataSource.upsert(id: record.id, payload: payload) }
        try await audit.log(AuditEvent(action: isNew ? .recordCreated : .recordUpdated, recordID: record.id))
    }

    func delete(id: UUID) async throws {
        try perform { try dataSource.delete(id: id) }
        try await audit.log(AuditEvent(action: .recordDeleted, recordID: id))
    }

    func deleteAll() async throws {
        try perform { try dataSource.deleteAll() }
    }

    static func associatedData(for id: UUID) -> Data {
        Data("record:\(id.uuidString)".utf8)
    }

    private func decrypt(_ stored: PersistedRecord) throws -> MedicalRecord {
        let plaintext = try cipher.open(stored.payload, associatedData: Self.associatedData(for: stored.id))
        let record = try decoder.decode(MedicalRecord.self, from: plaintext)
        guard record.id == stored.id else { throw AppError.integrityCheckFailed }
        return record
    }

    /// Maps SwiftData errors to `AppError.persistence`.
    private func perform<T>(_ work: () throws -> T) throws -> T {
        do {
            return try work()
        } catch let error as AppError {
            throw error
        } catch {
            throw AppError.persistence
        }
    }
}
