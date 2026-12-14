import SwiftUI
import UIKit

@MainActor
protocol Coordinator: AnyObject {
    var navigationController: UINavigationController { get }
    func start()
}

@MainActor
protocol ChildCoordinator: Coordinator {
    var parentCoordinator: Coordinator? { get set }
}

/// Root coordinator. Shows the lock screen while locked and the records flow while unlocked.
/// Locking discards every child coordinator, screen, and ViewModel, so no decrypted record stays
/// in memory (H-TS-02).
@MainActor
final class AppCoordinator: Coordinator {
    let navigationController: UINavigationController
    private let dependencies: Dependencies
    private var childCoordinators: [Coordinator] = []

    init(navigationController: UINavigationController, dependencies: Dependencies) {
        self.navigationController = navigationController
        self.dependencies = dependencies
    }

    func start() {
        dependencies.lockController.onLockStateChange = { [weak self] isLocked in
            if isLocked { self?.showLock() } else { self?.showMainFlow() }
        }
        showLock()
    }

    private func showLock() {
        navigationController.presentedViewController?.dismiss(animated: false)
        childCoordinators.removeAll()
        dependencies.exporter.removeTemporaryFiles()
        let host = UIHostingController(rootView: LockView(viewModel: LockViewModel(lockController: dependencies.lockController)))
        navigationController.setNavigationBarHidden(true, animated: false)
        navigationController.setViewControllers([host], animated: false)
    }

    private func showMainFlow() {
        navigationController.setNavigationBarHidden(false, animated: false)
        let records = RecordsCoordinator(navigationController: navigationController, dependencies: dependencies)
        records.parentCoordinator = self
        childCoordinators = [records]
        records.start()
    }
}
