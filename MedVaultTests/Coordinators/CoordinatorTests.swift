import SwiftUI
import XCTest
@testable import MedVault

@MainActor
final class CoordinatorTests: XCTestCase {
    private var dependencies: Dependencies!
    private var navigationController: UINavigationController!
    private var window: UIWindow!

    override func setUp() async throws {
        dependencies = try Dependencies.uiTesting()
        navigationController = UINavigationController()
        window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = navigationController
        window.makeKeyAndVisible()
    }

    override func tearDown() async throws {
        window.isHidden = true
        window = nil
    }

    func test_appCoordinator_startsOnLockScreen() {
        let sut = AppCoordinator(navigationController: navigationController, dependencies: dependencies)

        sut.start()

        XCTAssertTrue(navigationController.viewControllers.first is UIHostingController<LockView>)
        XCTAssertTrue(navigationController.isNavigationBarHidden)
    }

    func test_appCoordinator_unlockShowsRecords_lockReturnsToLockScreen() async throws {
        let sut = AppCoordinator(navigationController: navigationController, dependencies: dependencies)
        sut.start()

        try await dependencies.lockController.unlock()
        XCTAssertTrue(navigationController.viewControllers.first is UIHostingController<RecordListView>)

        dependencies.lockController.lock()
        XCTAssertEqual(navigationController.viewControllers.count, 1)
        XCTAssertTrue(navigationController.viewControllers.first is UIHostingController<LockView>)
    }

    func test_recordsCoordinator_showDetailPushes_andDeletePopsToRoot() async throws {
        let sut = RecordsCoordinator(navigationController: navigationController, dependencies: dependencies)
        sut.start()

        sut.showDetail(recordID: UUID())
        XCTAssertEqual(navigationController.viewControllers.count, 2)
        XCTAssertTrue(navigationController.viewControllers.last is UIHostingController<RecordDetailView>)
        try await Task.sleep(for: .seconds(1)) // let the push animation finish

        sut.didDeleteRecord()
        try await Task.sleep(for: .seconds(1)) // let the pop animation finish
        XCTAssertEqual(navigationController.viewControllers.count, 1)
    }

    func test_recordsCoordinator_showSettingsPushesSettings() {
        let sut = RecordsCoordinator(navigationController: navigationController, dependencies: dependencies)
        sut.start()

        sut.showSettings()

        XCTAssertTrue(navigationController.viewControllers.last is UIHostingController<SettingsView>)
    }
}
