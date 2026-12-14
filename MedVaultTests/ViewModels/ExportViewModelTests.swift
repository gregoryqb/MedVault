import XCTest
@testable import MedVault

@MainActor
final class ExportViewModelTests: XCTestCase {
    private var repository: MockRecordsRepository!
    private var authenticator: StubDeviceAuthenticator!
    private var exporter: MockRecordExporter!
    private var audit: MockAuditRepository!
    private var navigation: ExportNavigationSpy!
    private var sut: ExportViewModel!

    override func setUp() async throws {
        repository = MockRecordsRepository()
        repository.records = [
            .fixture(type: .immunization, title: "Flu shot"),
            .fixture(type: .labResult, title: "CBC"),
        ]
        authenticator = StubDeviceAuthenticator()
        exporter = MockRecordExporter()
        audit = MockAuditRepository()
        navigation = ExportNavigationSpy()
        sut = ExportViewModel(repository: repository, authenticator: authenticator, exporter: exporter, audit: audit)
        sut.coordinator = navigation
        await sut.load()
    }

    func test_scope_filtersSelectedRecords() {
        XCTAssertEqual(sut.selectedRecords.count, 2)

        sut.scope = .type(.labResult)

        XCTAssertEqual(sut.selectedRecords.map(\.title), ["CBC"])
    }

    func test_export_requiresAuthenticationThenAuditsAndShares() async {
        await sut.export()

        XCTAssertEqual(authenticator.authenticateCallCount, 1)
        XCTAssertEqual(exporter.exportedRecords.first?.count, 2)
        XCTAssertEqual(audit.events.map(\.action), [.exported])
        XCTAssertEqual(audit.events.first?.count, 2)
        XCTAssertEqual(navigation.sharedURLs, [exporter.url])
    }

    func test_export_whenAuthenticationFails_writesNothing() async {
        authenticator.result = .failure(.authenticationFailed)

        await sut.export()

        XCTAssertTrue(exporter.exportedRecords.isEmpty)
        XCTAssertTrue(audit.events.isEmpty)
        XCTAssertTrue(navigation.sharedURLs.isEmpty)
        XCTAssertEqual(sut.errorMessage, AppError.authenticationFailed.userMessage)
    }

    func test_export_whenCancelled_showsNoError() async {
        authenticator.result = .failure(.authenticationCancelled)

        await sut.export()

        XCTAssertTrue(exporter.exportedRecords.isEmpty)
        XCTAssertNil(sut.errorMessage)
    }

    func test_closingShareSheet_deletesTemporaryFileAndFinishes() async {
        await sut.export()

        navigation.completeShare()

        XCTAssertEqual(exporter.removeTemporaryFilesCallCount, 1)
        XCTAssertEqual(navigation.finishCount, 1)
    }

    func test_cannotExportEmptySelection() async {
        repository.records = []
        await sut.load()

        XCTAssertFalse(sut.canExport)
        await sut.export()
        XCTAssertEqual(authenticator.authenticateCallCount, 0)
    }
}

@MainActor
final class LockAndSettingsViewModelTests: XCTestCase {
    func test_lockViewModel_withoutPasscode_showsPasscodeRequired() {
        let controller = AppLockController(authenticator: StubDeviceAuthenticator(isPasscodeSet: false),
                                           auditRepository: MockAuditRepository())

        XCTAssertEqual(LockViewModel(lockController: controller).state, .passcodeRequired)
    }

    func test_lockViewModel_unlockFailure_showsMessage() async {
        let controller = AppLockController(
            authenticator: StubDeviceAuthenticator(result: .failure(.authenticationFailed)),
            auditRepository: MockAuditRepository()
        )
        let sut = LockViewModel(lockController: controller)

        await sut.unlock()

        XCTAssertEqual(sut.state, .failed(AppError.authenticationFailed.userMessage))
        XCTAssertTrue(controller.isLocked)
    }

    func test_lockViewModel_unlockSuccess_unlocksController() async {
        let controller = AppLockController(authenticator: StubDeviceAuthenticator(), auditRepository: MockAuditRepository())
        let sut = LockViewModel(lockController: controller)

        await sut.unlock()

        XCTAssertEqual(sut.state, .idle)
        XCTAssertFalse(controller.isLocked)
    }

    func test_settings_eraseAll_erasesThenLocks() async throws {
        let controller = AppLockController(authenticator: StubDeviceAuthenticator(), auditRepository: MockAuditRepository())
        try await controller.unlock()
        let eraser = DataEraserSpy()
        let sut = SettingsViewModel(eraser: eraser, lockController: controller)

        await sut.eraseAllData()

        XCTAssertEqual(eraser.eraseCount, 1)
        XCTAssertTrue(controller.isLocked)
        XCTAssertEqual(sut.autoLockMinutes, 5)
    }

    func test_settings_eraseFailure_staysUnlockedWithError() async throws {
        let controller = AppLockController(authenticator: StubDeviceAuthenticator(), auditRepository: MockAuditRepository())
        try await controller.unlock()
        let eraser = DataEraserSpy()
        eraser.error = .keyUnavailable
        let sut = SettingsViewModel(eraser: eraser, lockController: controller)

        await sut.eraseAllData()

        XCTAssertFalse(controller.isLocked)
        XCTAssertEqual(sut.errorMessage, AppError.keyUnavailable.userMessage)
    }
}
