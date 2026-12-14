import Foundation
@testable import MedVault

@MainActor
final class RecordListNavigationSpy: RecordListNavigating {
    private(set) var shownDetailIDs: [UUID] = []
    private(set) var editorRequests: [MedicalRecord?] = []
    private(set) var exportCount = 0
    private(set) var settingsCount = 0

    func showDetail(recordID: UUID) { shownDetailIDs.append(recordID) }
    func showEditor(for record: MedicalRecord?) { editorRequests.append(record) }
    func showExport() { exportCount += 1 }
    func showSettings() { settingsCount += 1 }
}

@MainActor
final class RecordDetailNavigationSpy: RecordDetailNavigating {
    private(set) var editorRequests: [MedicalRecord?] = []
    private(set) var didDeleteCount = 0

    func showEditor(for record: MedicalRecord?) { editorRequests.append(record) }
    func didDeleteRecord() { didDeleteCount += 1 }
}

@MainActor
final class RecordEditorNavigationSpy: RecordEditorNavigating {
    private(set) var savedRecords: [MedicalRecord] = []
    private(set) var cancelCount = 0

    func editorDidSave(_ record: MedicalRecord) { savedRecords.append(record) }
    func editorDidCancel() { cancelCount += 1 }
}

@MainActor
final class ExportNavigationSpy: ExportNavigating {
    private(set) var sharedURLs: [URL] = []
    private(set) var finishCount = 0
    private var completions: [() -> Void] = []

    func presentShareSheet(for url: URL, completion: @escaping () -> Void) {
        sharedURLs.append(url)
        completions.append(completion)
    }

    func exportDidFinish() { finishCount += 1 }

    /// Simulates the user closing the share sheet.
    func completeShare() {
        completions.forEach { $0() }
        completions.removeAll()
    }
}

@MainActor
final class DataEraserSpy: DataErasing {
    var error: AppError?
    private(set) var eraseCount = 0

    func eraseAll() async throws {
        eraseCount += 1
        if let error { throw error }
    }
}
