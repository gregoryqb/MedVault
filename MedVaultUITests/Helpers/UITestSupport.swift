import XCTest

extension XCUIElement {
    /// Taps a text field and types into it. Readiness is decided only by the field's own
    /// `hasKeyboardFocus`, never by the software keyboard being on screen (it is hidden when the
    /// simulator's hardware keyboard is connected, and already visible when moving between fields).
    func typeTextRobustly(
        _ text: String,
        app: XCUIApplication,
        attempts: Int = 3,
        focusTimeout: TimeInterval = 1
    ) {
        _ = waitForExistence(timeout: 10)
        for _ in 0..<max(1, attempts) {
            if hasKeyboardFocusNow { break }
            tap()
            if waitForKeyboardFocus(timeout: focusTimeout) { break }
        }
        typeText(text)
    }

    private var hasKeyboardFocusNow: Bool {
        (value(forKey: "hasKeyboardFocus") as? Bool) ?? false
    }

    private func waitForKeyboardFocus(timeout: TimeInterval) -> Bool {
        let focused = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "hasKeyboardFocus == true"),
            object: self
        )
        return XCTWaiter().wait(for: [focused], timeout: timeout) == .completed
    }
}

extension XCUIApplication {
    /// No-op when no keyboard is shown.
    func dismissKeyboardIfPresent() {
        guard keyboards.firstMatch.exists else { return }
        if keyboards.buttons["Return"].exists {
            keyboards.buttons["Return"].tap()
        } else if keyboards.buttons["Done"].exists {
            keyboards.buttons["Done"].tap()
        } else {
            coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        }
    }

    /// Taps a button that may be covered by the keyboard accessory bar.
    /// Pass the button's accessibilityIdentifier (§4.2, identifier-only queries).
    func tapButtonTolerantOfKeyboard(_ identifier: String) {
        let button = buttons[identifier].firstMatch
        _ = button.waitForExistence(timeout: 10)
        button.tap()
        if button.exists, keyboards.firstMatch.exists {
            dismissKeyboardIfPresent()
            button.tap()
        }
    }
}
