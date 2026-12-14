import XCTest
@testable import MedVault

@MainActor
final class RecordEditorViewModelTests: XCTestCase {
    private var repository: MockRecordsRepository!
    private var navigation: RecordEditorNavigationSpy!

    override func setUp() async throws {
        repository = MockRecordsRepository()
        navigation = RecordEditorNavigationSpy()
    }

    private func makeSUT(record: MedicalRecord? = nil) -> RecordEditorViewModel {
        let sut = RecordEditorViewModel(record: record, repository: repository)
        sut.coordinator = navigation
        return sut
    }

    func test_newRecord_cannotSaveUntilTitleEntered() {
        let sut = makeSUT()
        XCTAssertTrue(sut.isNew)
        XCTAssertFalse(sut.canSave)

        sut.title = "   "
        XCTAssertFalse(sut.canSave)

        sut.title = "Flu shot"
        XCTAssertTrue(sut.canSave)
    }

    func test_save_newRecord_trimsFieldsAndNotifiesCoordinator() async throws {
        let sut = makeSUT()
        sut.type = .immunization
        sut.title = "  Flu shot "
        sut.provider = " CVS "
        sut.notes = " Left arm \n"

        await sut.save()

        let saved = try XCTUnwrap(repository.savedRecords.first)
        XCTAssertEqual(saved.type, .immunization)
        XCTAssertEqual(saved.title, "Flu shot")
        XCTAssertEqual(saved.provider, "CVS")
        XCTAssertEqual(saved.notes, "Left arm")
        XCTAssertEqual(navigation.savedRecords.map(\.id), [saved.id])
        XCTAssertNil(sut.errorMessage)
    }

    func test_save_existingRecord_keepsID() async throws {
        let original = MedicalRecord.fixture()
        let sut = makeSUT(record: original)
        XCTAssertFalse(sut.isNew)
        sut.notes = "Changed"

        await sut.save()

        XCTAssertEqual(repository.savedRecords.first?.id, original.id)
        XCTAssertEqual(repository.savedRecords.first?.notes, "Changed")
    }

    func test_save_failure_showsErrorAndStaysOpen() async {
        repository.saveError = .encryption
        let sut = makeSUT()
        sut.title = "Flu shot"

        await sut.save()

        XCTAssertEqual(sut.errorMessage, AppError.encryption.userMessage)
        XCTAssertTrue(navigation.savedRecords.isEmpty)
    }

    func test_hasChanges_tracksEdits() {
        let sut = makeSUT(record: .fixture())
        XCTAssertFalse(sut.hasChanges)

        sut.title = "Different"

        XCTAssertTrue(sut.hasChanges)
    }

    func test_cancel_notifiesCoordinator() {
        let sut = makeSUT()

        sut.cancel()

        XCTAssertEqual(navigation.cancelCount, 1)
    }
}

@MainActor
final class RecordDetailViewModelTests: XCTestCase {
    func test_load_success_setsRecord() async {
        let repository = MockRecordsRepository()
        let record = MedicalRecord.fixture()
        repository.records = [record]
        let sut = RecordDetailViewModel(recordID: record.id, repository: repository)

        await sut.load()

        XCTAssertEqual(sut.state, .success(record))
        XCTAssertEqual(repository.fetchedIDs, [record.id])
    }

    func test_load_integrityFailure_showsMessage() async {
        let repository = MockRecordsRepository()
        repository.fetchError = .integrityCheckFailed
        let sut = RecordDetailViewModel(recordID: UUID(), repository: repository)

        await sut.load()

        XCTAssertEqual(sut.state, .failure(AppError.integrityCheckFailed.userMessage))
    }

    func test_edit_and_delete_forwardToCoordinator() async {
        let repository = MockRecordsRepository()
        let record = MedicalRecord.fixture()
        repository.records = [record]
        let navigation = RecordDetailNavigationSpy()
        let sut = RecordDetailViewModel(recordID: record.id, repository: repository)
        sut.coordinator = navigation
        await sut.load()

        sut.edit()
        await sut.delete()

        XCTAssertEqual(navigation.editorRequests.first??.id, record.id)
        XCTAssertEqual(repository.deletedIDs, [record.id])
        XCTAssertEqual(navigation.didDeleteCount, 1)
    }
}
