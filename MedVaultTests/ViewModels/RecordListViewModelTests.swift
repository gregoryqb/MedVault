import XCTest
@testable import MedVault

@MainActor
final class RecordListViewModelTests: XCTestCase {
    private var repository: MockRecordsRepository!
    private var navigation: RecordListNavigationSpy!
    private var sut: RecordListViewModel!

    override func setUp() async throws {
        repository = MockRecordsRepository()
        navigation = RecordListNavigationSpy()
        sut = RecordListViewModel(repository: repository)
        sut.coordinator = navigation
    }

    func test_load_success_setsRecords() async {
        repository.records = [.fixture(title: "A"), .fixture(title: "B")]

        await sut.load()

        XCTAssertEqual(sut.state.value?.map(\.title), ["A", "B"])
    }

    func test_load_empty_setsEmptySuccess() async {
        await sut.load()

        XCTAssertEqual(sut.state, .success([]))
    }

    func test_load_failure_setsUserMessage() async {
        repository.fetchAllError = .persistence

        await sut.load()

        XCTAssertEqual(sut.state, .failure(AppError.persistence.userMessage))
    }

    func test_load_reportsUnreadableCount() async {
        repository.unreadableCount = 2

        await sut.load()

        XCTAssertEqual(sut.unreadableCount, 2)
    }

    func test_searchText_filtersByTitleProviderAndNotes() async {
        repository.records = [
            .fixture(title: "Flu shot", provider: "CVS", notes: ""),
            .fixture(title: "Physical", provider: "Dr. Lee", notes: "fasting glucose"),
            .fixture(title: "Allergy", provider: "", notes: ""),
        ]
        await sut.load()

        sut.searchText = "lee"
        XCTAssertEqual(sut.visibleRecords.map(\.title), ["Physical"])

        sut.searchText = "GLUCOSE"
        XCTAssertEqual(sut.visibleRecords.map(\.title), ["Physical"])

        sut.searchText = ""
        XCTAssertEqual(sut.visibleRecords.count, 3)
    }

    func test_typeFilter_combinesWithSearch() async {
        repository.records = [
            .fixture(type: .immunization, title: "Flu shot"),
            .fixture(type: .medication, title: "Flu medicine"),
            .fixture(type: .immunization, title: "Tetanus"),
        ]
        await sut.load()

        sut.typeFilter = .immunization
        XCTAssertEqual(sut.visibleRecords.map(\.title), ["Flu shot", "Tetanus"])

        sut.searchText = "flu"
        XCTAssertEqual(sut.visibleRecords.map(\.title), ["Flu shot"])
        XCTAssertTrue(sut.isFiltering)
    }

    func test_delete_removesAndReloads() async {
        let record = MedicalRecord.fixture()
        repository.records = [record]
        await sut.load()

        await sut.delete(record)

        XCTAssertEqual(repository.deletedIDs, [record.id])
        XCTAssertEqual(sut.state, .success([]))
    }

    func test_delete_failure_setsActionError() async {
        let record = MedicalRecord.fixture()
        repository.records = [record]
        repository.deleteError = .persistence
        await sut.load()

        await sut.delete(record)

        XCTAssertEqual(sut.actionError, AppError.persistence.userMessage)
        XCTAssertEqual(sut.state.value?.count, 1)
    }

    func test_intents_forwardToCoordinator() {
        let record = MedicalRecord.fixture()

        sut.select(record)
        sut.addRecord()
        sut.export()
        sut.openSettings()

        XCTAssertEqual(navigation.shownDetailIDs, [record.id])
        XCTAssertEqual(navigation.editorRequests.count, 1)
        XCTAssertNil(navigation.editorRequests.first ?? nil)
        XCTAssertEqual(navigation.exportCount, 1)
        XCTAssertEqual(navigation.settingsCount, 1)
    }
}
