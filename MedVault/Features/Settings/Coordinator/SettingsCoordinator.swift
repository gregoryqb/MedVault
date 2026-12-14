import SwiftUI
import UIKit

@MainActor
final class SettingsCoordinator: ChildCoordinator {
    let navigationController: UINavigationController
    weak var parentCoordinator: Coordinator?
    private let dependencies: Dependencies

    init(navigationController: UINavigationController, dependencies: Dependencies) {
        self.navigationController = navigationController
        self.dependencies = dependencies
    }

    func start() {
        let viewModel = SettingsViewModel(eraser: dependencies.eraser, lockController: dependencies.lockController)
        viewModel.coordinator = self
        push(SettingsView(viewModel: viewModel))
    }

    private func push(_ view: some View) {
        let host = UIHostingController(rootView: view)
        host.navigationItem.largeTitleDisplayMode = .never
        navigationController.pushViewController(host, animated: true)
    }
}

extension SettingsCoordinator: SettingsNavigating {
    func showActivityLog() {
        push(AuditLogView(viewModel: AuditLogViewModel(repository: dependencies.auditRepository)))
    }

    func showPrivacyNotice() {
        push(PrivacyNoticeView())
    }
}
