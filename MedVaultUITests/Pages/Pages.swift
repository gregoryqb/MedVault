import XCTest

struct LockPage {
    let app: XCUIApplication

    var unlockButton: XCUIElement { app.buttons["lock.unlockButton"] }
    var passcodeRequiredMessage: XCUIElement { app.staticTexts["lock.passcodeRequired"] }

    func unlock() {
        XCTAssertTrue(unlockButton.waitForExistence(timeout: 10), "Lock screen not shown")
        unlockButton.tap()
        XCTAssertTrue(RecordListPage(app: app).addButton.waitForExistence(timeout: 10), "Record list not shown after unlock")
    }
}

struct RecordListPage {
    let app: XCUIApplication

    var addButton: XCUIElement { app.buttons["records.add"] }
    var settingsButton: XCUIElement { app.buttons["records.settings"] }
    var exportButton: XCUIElement { app.buttons["records.export"] }
    var rows: XCUIElementQuery { app.buttons.matching(identifier: "records.row") }
    var emptyState: XCUIElement { app.otherElements["records.empty"] }
    var searchField: XCUIElement { app.searchFields.firstMatch }

    func row(containing text: String) -> XCUIElement {
        rows.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func addRecord(title: String, provider: String? = nil, notes: String? = nil) {
        addButton.tap()
        RecordEditorPage(app: app).fill(title: title, provider: provider, notes: notes)
        RecordEditorPage(app: app).save()
        XCTAssertTrue(row(containing: title).waitForExistence(timeout: 10), "\(title) not in list after save")
    }
}

struct RecordEditorPage {
    let app: XCUIApplication

    var titleField: XCUIElement { app.textFields["editor.title"] }
    var providerField: XCUIElement { app.textFields["editor.provider"] }
    var notesField: XCUIElement { app.textFields["editor.notes"] }
    var saveButton: XCUIElement { app.buttons["editor.save"] }

    func fill(title: String? = nil, provider: String? = nil, notes: String? = nil) {
        XCTAssertTrue(titleField.waitForExistence(timeout: 10), "Editor not shown")
        if let title { titleField.typeTextRobustly(title, app: app) }
        if let provider { providerField.typeTextRobustly(provider, app: app) }
        if let notes { notesField.typeTextRobustly(notes, app: app) }
    }

    func save() {
        app.tapButtonTolerantOfKeyboard("editor.save")
        XCTAssertTrue(saveButton.waitForNonExistence(timeout: 10), "Editor did not close after save")
    }
}
