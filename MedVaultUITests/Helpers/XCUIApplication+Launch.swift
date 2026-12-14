import XCTest

extension XCUIApplication {
    /// In-memory store, in-memory key, stub authenticator (DEBUG builds only). Every launch starts empty.
    func launchForUITesting(extraArguments: [String] = []) {
        launchArguments += ["-ui-testing"] + extraArguments
        launch()
    }
}
