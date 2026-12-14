import Foundation
import Observation

@MainActor
protocol RecordDetailNavigating: AnyObject {
    func showEditor(for record: MedicalRecord?)
    func didDeleteRecord()
}

@MainActor
@Observable
final class RecordDetailViewModel {
    private(set) var state: LoadState<MedicalRecord> = .idle
    private(set) var actionError: String?

    weak var coordinator: RecordDetailNavigating?
    let recordID: UUID
    private let repository: RecordsRepositoryProtocol
    private let pasteboard: PasteboardGuard?

    init(recordID: UUID, repository: RecordsRepositoryProtocol, pasteboard: PasteboardGuard? = nil) {
        self.recordID = recordID
        self.repository = repository
        self.pasteboard = pasteboard
    }

    func load() async {
        if state.value == nil { state = .loading }
        do {
            state = .success(try await repository.fetch(id: recordID))
        } catch let error as AppError {
            state = .failure(error.userMessage)
        } catch {
            state = .failure(AppError.unknown.userMessage)
        }
    }

    func edit() {
        guard let record = state.value else { return }
        coordinator?.showEditor(for: record)
    }

    func delete() async {
        do {
            try await repository.delete(id: recordID)
            coordinator?.didDeleteRecord()
        } catch let error as AppError {
            actionError = error.userMessage
        } catch {
            actionError = AppError.unknown.userMessage
        }
    }

    /// Copies the notes with local-only, expiring pasteboard options (H-PS-03).
    func copyNotes() {
        guard let notes = state.value?.notes, !notes.isEmpty else { return }
        pasteboard?.copy(notes)
    }

    func clearActionError() { actionError = nil }
}
