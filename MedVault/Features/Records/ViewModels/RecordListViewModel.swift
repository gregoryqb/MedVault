import Foundation
import Observation

@MainActor
protocol RecordListNavigating: AnyObject {
    func showDetail(recordID: UUID)
    func showEditor(for record: MedicalRecord?)
    func showExport()
    func showSettings()
}

@MainActor
@Observable
final class RecordListViewModel {
    private(set) var state: LoadState<[MedicalRecord]> = .idle
    private(set) var unreadableCount = 0
    private(set) var actionError: String?
    var searchText = ""
    var typeFilter: RecordType?

    weak var coordinator: RecordListNavigating?
    private let repository: RecordsRepositoryProtocol

    init(repository: RecordsRepositoryProtocol) {
        self.repository = repository
    }

    /// Records after applying the search text and type filter.
    var visibleRecords: [MedicalRecord] {
        (state.value ?? []).filter { record in
            (typeFilter == nil || record.type == typeFilter) && record.matches(query: searchText)
        }
    }

    var isFiltering: Bool {
        typeFilter != nil || !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    func load() async {
        if state.value == nil { state = .loading }
        do {
            let result = try await repository.fetchAll()
            unreadableCount = result.unreadableCount
            state = .success(result.records)
        } catch let error as AppError {
            state = .failure(error.userMessage)
        } catch {
            state = .failure(AppError.unknown.userMessage)
        }
    }

    func delete(_ record: MedicalRecord) async {
        do {
            try await repository.delete(id: record.id)
            actionError = nil
            await load()
        } catch let error as AppError {
            actionError = error.userMessage
        } catch {
            actionError = AppError.unknown.userMessage
        }
    }

    func clearActionError() { actionError = nil }

    func select(_ record: MedicalRecord) { coordinator?.showDetail(recordID: record.id) }
    func addRecord() { coordinator?.showEditor(for: nil) }
    func export() { coordinator?.showExport() }
    func openSettings() { coordinator?.showSettings() }
}
