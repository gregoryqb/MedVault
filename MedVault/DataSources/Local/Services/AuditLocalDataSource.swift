import Foundation
import SwiftData

@MainActor
protocol AuditLocalDataSourceProtocol {
    func insert(id: UUID, timestamp: Date, payload: Data) throws
    func recent(limit: Int) throws -> [PersistedAuditEvent]
    func deleteAll() throws
}

@MainActor
final class AuditLocalDataSource: AuditLocalDataSourceProtocol {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func insert(id: UUID, timestamp: Date, payload: Data) throws {
        context.insert(PersistedAuditEvent(id: id, timestamp: timestamp, payload: payload))
        try context.save()
    }

    func recent(limit: Int) throws -> [PersistedAuditEvent] {
        var descriptor = FetchDescriptor<PersistedAuditEvent>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return try context.fetch(descriptor)
    }

    func deleteAll() throws {
        try context.delete(model: PersistedAuditEvent.self)
        try context.save()
    }
}
