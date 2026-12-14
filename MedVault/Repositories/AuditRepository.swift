import Foundation

/// H-TS-05 Audit controls — 45 CFR 164.312(b) "record and examine activity in information systems
/// that contain or use electronic protected health information" (eCFR 2026-12-08).
@MainActor
protocol AuditRepositoryProtocol: AnyObject {
    func log(_ event: AuditEvent) async throws
    func recent(limit: Int) async throws -> [AuditEvent]
    func deleteAll() async throws
}

@MainActor
final class AuditRepository: AuditRepositoryProtocol {
    private let dataSource: AuditLocalDataSourceProtocol
    private let cipher: RecordCiphering
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(dataSource: AuditLocalDataSourceProtocol, cipher: RecordCiphering) {
        self.dataSource = dataSource
        self.cipher = cipher
    }

    func log(_ event: AuditEvent) async throws {
        do {
            let plaintext = try encoder.encode(event)
            let payload = try cipher.seal(plaintext, associatedData: Self.associatedData(for: event.id))
            try dataSource.insert(id: event.id, timestamp: event.timestamp, payload: payload)
        } catch let error as AppError {
            throw error
        } catch {
            throw AppError.persistence
        }
    }

    /// Newest first. Entries that fail verification are skipped (they predate an erase, or were altered).
    func recent(limit: Int = 200) async throws -> [AuditEvent] {
        let stored: [PersistedAuditEvent]
        do {
            stored = try dataSource.recent(limit: limit)
        } catch {
            throw AppError.persistence
        }
        return stored.compactMap { item in
            guard let plaintext = try? cipher.open(item.payload, associatedData: Self.associatedData(for: item.id)) else {
                return nil
            }
            return try? decoder.decode(AuditEvent.self, from: plaintext)
        }
    }

    func deleteAll() async throws {
        do {
            try dataSource.deleteAll()
        } catch {
            throw AppError.persistence
        }
    }

    static func associatedData(for id: UUID) -> Data {
        Data("audit:\(id.uuidString)".utf8)
    }
}
