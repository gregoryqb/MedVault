import Foundation
import Observation

@MainActor
protocol ExportNavigating: AnyObject {
    func presentShareSheet(for url: URL, completion: @escaping () -> Void)
    func exportDidFinish()
}

@MainActor
@Observable
final class ExportViewModel {
    enum Scope: Hashable {
        case all
        case type(RecordType)
    }

    var scope: Scope = .all
    private(set) var records: [MedicalRecord] = []
    private(set) var isLoaded = false
    private(set) var isExporting = false
    private(set) var errorMessage: String?

    weak var coordinator: ExportNavigating?
    private let repository: RecordsRepositoryProtocol
    private let authenticator: DeviceAuthenticating
    private let exporter: RecordExporting
    private let audit: AuditRepositoryProtocol
    private let now: () -> Date

    init(
        repository: RecordsRepositoryProtocol,
        authenticator: DeviceAuthenticating,
        exporter: RecordExporting,
        audit: AuditRepositoryProtocol,
        now: @escaping () -> Date = Date.init
    ) {
        self.repository = repository
        self.authenticator = authenticator
        self.exporter = exporter
        self.audit = audit
        self.now = now
    }

    var selectedRecords: [MedicalRecord] {
        switch scope {
        case .all: records
        case .type(let type): records.filter { $0.type == type }
        }
    }

    var canExport: Bool { !selectedRecords.isEmpty && !isExporting }

    func load() async {
        do {
            records = try await repository.fetchAll().records
            isLoaded = true
        } catch let error as AppError {
            errorMessage = error.userMessage
        } catch {
            errorMessage = AppError.unknown.userMessage
        }
    }

    /// Re-authenticates the device owner, writes the PDF, logs the export, then hands the file to
    /// the share sheet. The temporary file is deleted when the share sheet closes.
    func export() async {
        guard canExport else { return }
        isExporting = true
        defer { isExporting = false }
        let toExport = selectedRecords
        do {
            try await authenticator.authenticate(reason: String(localized: "Export your medical records"))
            let url = try exporter.exportPDF(records: toExport, generatedAt: now())
            try await audit.log(AuditEvent(action: .exported, count: toExport.count))
            errorMessage = nil
            coordinator?.presentShareSheet(for: url) { [weak self] in
                self?.shareDidComplete()
            }
        } catch AppError.authenticationCancelled {
            errorMessage = nil
        } catch let error as AppError {
            exporter.removeTemporaryFiles()
            errorMessage = error.userMessage
        } catch {
            exporter.removeTemporaryFiles()
            errorMessage = AppError.unknown.userMessage
        }
    }

    func shareDidComplete() {
        exporter.removeTemporaryFiles()
        coordinator?.exportDidFinish()
    }

    func cancel() {
        coordinator?.exportDidFinish()
    }
}
