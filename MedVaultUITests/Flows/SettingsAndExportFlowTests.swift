import XCTest

final class SettingsAndExportFlowTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchForUITesting()
        LockPage(app: app).unlock()
    }

    func test_settings_showsAutoLockAndOpensPrivacyNoticeAndActivityLog() {
        RecordListPage(app: app).settingsButton.tap()

        let autoLock = app.descendants(matching: .any)["settings.autoLock"]
        XCTAssertTrue(autoLock.waitForExistence(timeout: 5))
        XCTAssertTrue(autoLock.label.contains("5 minutes"), "Auto-lock label was: \(autoLock.label)")

        app.buttons["settings.privacyNotice"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["privacyNotice.content"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        app.buttons["settings.activityLog"].tap()
        let unlockedRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == 'auditLog.row' AND label CONTAINS 'Unlocked'")).firstMatch
        XCTAssertTrue(unlockedRow.waitForExistence(timeout: 5), "Unlock was not recorded in the activity log")
    }

    func test_eraseAllData_returnsToLockAndLeavesNoRecords() {
        RecordListPage(app: app).addRecord(title: "To be erased")
        RecordListPage(app: app).settingsButton.tap()

        app.buttons["settings.erase"].tap()
        let confirm = app.buttons["settings.confirmErase"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        LockPage(app: app).unlock()
        XCTAssertTrue(app.buttons["records.emptyAdd"].waitForExistence(timeout: 5))
        XCTAssertFalse(RecordListPage(app: app).row(containing: "To be erased").exists)
    }

    func test_export_authenticatesAndPresentsShareSheet() {
        RecordListPage(app: app).addRecord(title: "Flu shot")
        RecordListPage(app: app).exportButton.tap()

        let exportButton = app.buttons["export.button"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 5))
        exportButton.tap()

        let shareSheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 10), "Share sheet not presented")
    }
}
