import XCTest

final class RecordFlowTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func test_launch_showsLockScreen_andUnlockShowsEmptyList() {
        app.launchForUITesting()

        XCTAssertTrue(LockPage(app: app).unlockButton.waitForExistence(timeout: 10))
        LockPage(app: app).unlock()

        XCTAssertTrue(app.buttons["records.emptyAdd"].waitForExistence(timeout: 5))
        XCTAssertEqual(RecordListPage(app: app).rows.count, 0)
    }

    func test_withoutDevicePasscode_unlockIsUnavailable() {
        app.launchForUITesting(extraArguments: ["-ui-testing-no-passcode"])

        XCTAssertTrue(app.staticTexts["lock.passcodeRequired"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["lock.unlockButton"].exists)
    }

    func test_addRecord_appearsInList_andDetailShowsFields() {
        app.launchForUITesting()
        LockPage(app: app).unlock()
        let list = RecordListPage(app: app)

        list.addRecord(title: "Flu shot", provider: "Corner Pharmacy", notes: "Left arm")
        list.row(containing: "Flu shot").tap()

        XCTAssertTrue(app.staticTexts["detail.title"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["detail.title"].label, "Flu shot")
        XCTAssertEqual(app.staticTexts["detail.notes"].label, "Left arm")
    }

    func test_editRecord_updatesDetail() {
        app.launchForUITesting()
        LockPage(app: app).unlock()
        let list = RecordListPage(app: app)
        list.addRecord(title: "Checkup")
        list.row(containing: "Checkup").tap()
        XCTAssertTrue(app.buttons["detail.edit"].waitForExistence(timeout: 5))

        app.buttons["detail.edit"].tap()
        let editor = RecordEditorPage(app: app)
        editor.fill(notes: "Bring fasting labs")
        editor.save()

        let notes = app.staticTexts["detail.notes"]
        XCTAssertTrue(notes.waitForExistence(timeout: 5), "Edited notes not shown on detail")
        XCTAssertTrue(notes.waitForLabel("Bring fasting labs"))
    }

    func test_deleteRecord_fromDetail_removesFromList() {
        app.launchForUITesting()
        LockPage(app: app).unlock()
        let list = RecordListPage(app: app)
        list.addRecord(title: "Old lab result")
        list.row(containing: "Old lab result").tap()

        let delete = app.buttons["detail.delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        let confirm = app.buttons["detail.confirmDelete"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.buttons["records.emptyAdd"].waitForExistence(timeout: 5))
        XCTAssertFalse(list.row(containing: "Old lab result").exists)
    }

    func test_search_narrowsListAndShowsNoResults() {
        app.launchForUITesting()
        LockPage(app: app).unlock()
        let list = RecordListPage(app: app)
        list.addRecord(title: "Flu shot")
        list.addRecord(title: "Blood panel")

        list.searchField.typeTextRobustly("blood", app: app)

        XCTAssertTrue(list.row(containing: "Blood panel").waitForExistence(timeout: 5))
        XCTAssertTrue(list.row(containing: "Flu shot").waitForNonExistence(timeout: 5))

        list.searchField.typeTextRobustly("zzz", app: app)
        XCTAssertTrue(list.row(containing: "Blood panel").waitForNonExistence(timeout: 5))
        XCTAssertEqual(list.rows.count, 0)
    }
}

extension XCUIElement {
    /// Waits until the element's label equals `label`.
    func waitForLabel(_ label: String, timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
