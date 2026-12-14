import Foundation
@testable import MedVault

@MainActor
final class MockAuditRepository: AuditRepositoryProtocol {
    private(set) var events: [AuditEvent] = []
    var logError: AppError?

    var actions: [AuditEvent.Action] { events.map(\.action) }

    func log(_ event: AuditEvent) async throws {
        if let logError { throw logError }
        events.append(event)
    }

    func recent(limit: Int) async throws -> [AuditEvent] {
        Array(events.reversed().prefix(limit))
    }

    func deleteAll() async throws {
        events.removeAll()
    }
}
