import Foundation
import SwiftData

/// Reads and writes encrypted record payloads. Knows nothing about decryption or domain models.
@MainActor
protocol RecordLocalDataSourceProtocol {
    func allRecords() throws -> [PersistedRecord]
    func record(id: UUID) throws -> PersistedRecord?
    func upsert(id: UUID, payload: Data) throws
    func delete(id: UUID) throws
    func deleteAll() throws
}

@MainActor
final class RecordLocalDataSource: RecordLocalDataSourceProtocol {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func allRecords() throws -> [PersistedRecord] {
        try context.fetch(FetchDescriptor<PersistedRecord>())
    }

    func record(id: UUID) throws -> PersistedRecord? {
        var descriptor = FetchDescriptor<PersistedRecord>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    func upsert(id: UUID, payload: Data) throws {
        if let existing = try record(id: id) {
            existing.payload = payload
        } else {
            context.insert(PersistedRecord(id: id, payload: payload))
        }
        try context.save()
    }

    func delete(id: UUID) throws {
        if let existing = try record(id: id) {
            context.delete(existing)
            try context.save()
        }
    }

    func deleteAll() throws {
        try context.delete(model: PersistedRecord.self)
        try context.save()
    }
}
