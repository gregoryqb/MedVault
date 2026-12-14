import Foundation
@testable import MedVault

@MainActor
final class MockRecordExporter: RecordExporting {
    var error: AppError?
    private(set) var exportedRecords: [[MedicalRecord]] = []
    private(set) var removeTemporaryFilesCallCount = 0
    let url = URL(fileURLWithPath: "/tmp/MedVaultTests/export.pdf")

    func exportPDF(records: [MedicalRecord], generatedAt: Date) throws -> URL {
        if let error { throw error }
        exportedRecords.append(records)
        return url
    }

    func removeTemporaryFiles() {
        removeTemporaryFilesCallCount += 1
    }
}
