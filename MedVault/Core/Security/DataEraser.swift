import Foundation

@MainActor
protocol DataErasing {
    func eraseAll() async throws
}

/// H-PS-03 Disposal — 45 CFR 164.310(d)(2)(i) (eCFR 2026-12-08).
/// Wipes every record, the audit log, temporary exports, and the encryption key.
@MainActor
final class DataEraser: DataErasing {
    private let recordsRepository: RecordsRepositoryProtocol
    private let auditRepository: AuditRepositoryProtocol
    private let exporter: RecordExporting
    private let keyStore: KeyStoring

    init(
        recordsRepository: RecordsRepositoryProtocol,
        auditRepository: AuditRepositoryProtocol,
        exporter: RecordExporting,
        keyStore: KeyStoring
    ) {
        self.recordsRepository = recordsRepository
        self.auditRepository = auditRepository
        self.exporter = exporter
        self.keyStore = keyStore
    }

    func eraseAll() async throws {
        try await recordsRepository.deleteAll()
        try await auditRepository.deleteAll()
        exporter.removeTemporaryFiles()
        try keyStore.deleteKey()
        // A fresh log, encrypted with the next key, starts with the erase event.
        try await auditRepository.log(AuditEvent(action: .dataErased))
    }
}
