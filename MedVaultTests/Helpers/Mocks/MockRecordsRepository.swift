import Foundation
@testable import MedVault

@MainActor
final class MockRecordsRepository: RecordsRepositoryProtocol {
    var records: [MedicalRecord] = []
    var unreadableCount = 0
    var fetchAllError: AppError?
    var fetchError: AppError?
    var saveError: AppError?
    var deleteError: AppError?

    private(set) var fetchAllCallCount = 0
    private(set) var fetchedIDs: [UUID] = []
    private(set) var savedRecords: [MedicalRecord] = []
    private(set) var deletedIDs: [UUID] = []
    private(set) var deleteAllCallCount = 0

    func fetchAll() async throws -> RecordFetchResult {
        fetchAllCallCount += 1
        if let fetchAllError { throw fetchAllError }
        return RecordFetchResult(records: records, unreadableCount: unreadableCount)
    }

    func fetch(id: UUID) async throws -> MedicalRecord {
        fetchedIDs.append(id)
        if let fetchError { throw fetchError }
        guard let record = records.first(where: { $0.id == id }) else { throw AppError.persistence }
        return record
    }

    func save(_ record: MedicalRecord) async throws {
        if let saveError { throw saveError }
        savedRecords.append(record)
        if let index = records.firstIndex(where: { $0.id == record.id }) {
            records[index] = record
        } else {
            records.append(record)
        }
    }

    func delete(id: UUID) async throws {
        if let deleteError { throw deleteError }
        deletedIDs.append(id)
        records.removeAll { $0.id == id }
    }

    func deleteAll() async throws {
        deleteAllCallCount += 1
        records.removeAll()
    }
}
