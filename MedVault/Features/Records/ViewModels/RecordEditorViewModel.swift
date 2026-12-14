import Foundation
import Observation

@MainActor
protocol RecordEditorNavigating: AnyObject {
    func editorDidSave(_ record: MedicalRecord)
    func editorDidCancel()
}

@MainActor
@Observable
final class RecordEditorViewModel {
    var type: RecordType
    var title: String
    var date: Date
    var provider: String
    var notes: String
    private(set) var isSaving = false
    private(set) var errorMessage: String?

    weak var coordinator: RecordEditorNavigating?
    let isNew: Bool
    private let original: MedicalRecord?
    private let repository: RecordsRepositoryProtocol

    init(record: MedicalRecord?, repository: RecordsRepositoryProtocol, defaultDate: Date = .now) {
        self.original = record
        self.isNew = record == nil
        self.repository = repository
        self.type = record?.type ?? .visit
        self.title = record?.title ?? ""
        self.date = record?.date ?? defaultDate
        self.provider = record?.provider ?? ""
        self.notes = record?.notes ?? ""
    }

    var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSaving
    }

    var hasChanges: Bool {
        guard let original else {
            return !title.isEmpty || !provider.isEmpty || !notes.isEmpty
        }
        return original.type != type || original.title != title || original.date != date
            || original.provider != provider || original.notes != notes
    }

    func save() async {
        guard canSave else {
            errorMessage = String(localized: "Enter a title for the record.")
            return
        }
        isSaving = true
        defer { isSaving = false }
        var record = original ?? MedicalRecord(type: type, title: title, date: date)
        record.type = type
        record.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        record.date = date
        record.provider = provider.trimmingCharacters(in: .whitespacesAndNewlines)
        record.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await repository.save(record)
            errorMessage = nil
            coordinator?.editorDidSave(record)
        } catch let error as AppError {
            errorMessage = error.userMessage
        } catch {
            errorMessage = AppError.unknown.userMessage
        }
    }

    func cancel() {
        coordinator?.editorDidCancel()
    }

    func clearError() { errorMessage = nil }
}
