import XCTest
@testable import MedVault

/// H-TS-03 file protection and backup exclusion, H-PS-03 disposal.
@MainActor
final class DataProtectionTests: XCTestCase {
    func test_storeDirectory_isExcludedFromBackupAndCompletelyProtected() throws {
        let directory = try PersistenceManager.storeDirectory()

        let values = try directory.resourceValues(forKeys: [.isExcludedFromBackupKey])
        XCTAssertEqual(values.isExcludedFromBackup, true)
        XCTAssertEqual(PersistenceManager.protection, .complete)
        #if !targetEnvironment(simulator)
        // The simulator's macOS file system has no data-protection classes; verify on device.
        let attributes = try FileManager.default.attributesOfItem(atPath: directory.path)
        XCTAssertEqual(attributes[.protectionKey] as? FileProtectionType, .complete)
        #endif
    }

    func test_pdfExport_writesProtectedPDF_andCleanupDeletesIt() throws {
        let exporter = RecordPDFExporter()
        let records = [MedicalRecord.fixture(title: "Flu shot", notes: "Left arm")]

        let url = try exporter.exportPDF(records: records, generatedAt: Date(timeIntervalSince1970: 1_780_000_000))

        let data = try Data(contentsOf: url)
        XCTAssertEqual(String(decoding: data.prefix(5), as: UTF8.self), "%PDF-")
        XCTAssertTrue(RecordPDFExporter.writeOptions.contains(.completeFileProtection))
        #if !targetEnvironment(simulator)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        XCTAssertEqual(attributes[.protectionKey] as? FileProtectionType, .complete)
        #endif

        exporter.removeTemporaryFiles()

        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    func test_pdfText_containsEveryRecordTitle() {
        let records = [MedicalRecord.fixture(title: "Flu shot"), MedicalRecord.fixture(title: "CBC panel")]

        let text = RecordPDFExporter.attributedText(for: records, generatedAt: .now).string

        XCTAssertTrue(text.contains("Flu shot"))
        XCTAssertTrue(text.contains("CBC panel"))
        XCTAssertTrue(text.contains("2 record(s)"))
    }

    func test_eraseAll_removesRecordsAuditKeyAndExports() async throws {
        let stack = try TestStack()
        let exporter = MockRecordExporter()
        let eraser = DataEraser(recordsRepository: stack.records, auditRepository: stack.audit,
                                exporter: exporter, keyStore: stack.keyStore)
        try await stack.records.save(.fixture())
        try await stack.records.save(.fixture(title: "Second"))
        let keyBefore = try stack.keyStore.loadOrCreateKey().withUnsafeBytes { Data($0) }

        try await eraser.eraseAll()

        let remaining = try await stack.records.fetchAll()
        XCTAssertEqual(remaining, RecordFetchResult(records: [], unreadableCount: 0))
        XCTAssertEqual(try stack.recordDataSource.allRecords().count, 0)
        let auditActions = try await stack.audit.recent(limit: 10).map(\.action)
        XCTAssertEqual(auditActions, [.dataErased])
        XCTAssertEqual(exporter.removeTemporaryFilesCallCount, 1)
        let keyAfter = try stack.keyStore.loadOrCreateKey().withUnsafeBytes { Data($0) }
        XCTAssertNotEqual(keyBefore, keyAfter)
    }
}
