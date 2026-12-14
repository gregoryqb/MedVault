import SwiftUI
import UIKit

/// Navigation for the records feature: list → detail, editor and export sheets, settings.
@MainActor
final class RecordsCoordinator: ChildCoordinator {
    let navigationController: UINavigationController
    weak var parentCoordinator: Coordinator?
    private let dependencies: Dependencies
    private var childCoordinators: [Coordinator] = []
    private weak var listViewModel: RecordListViewModel?
    private weak var detailViewModel: RecordDetailViewModel?

    init(navigationController: UINavigationController, dependencies: Dependencies) {
        self.navigationController = navigationController
        self.dependencies = dependencies
    }

    func start() {
        let viewModel = RecordListViewModel(repository: dependencies.recordsRepository)
        viewModel.coordinator = self
        listViewModel = viewModel
        let host = UIHostingController(rootView: RecordListView(viewModel: viewModel))
        host.navigationItem.largeTitleDisplayMode = .always
        navigationController.navigationBar.prefersLargeTitles = true
        navigationController.setViewControllers([host], animated: false)
    }

    private func reloadVisibleScreens() {
        Task {
            await listViewModel?.load()
            await detailViewModel?.load()
        }
    }
}

extension RecordsCoordinator: RecordListNavigating, RecordDetailNavigating {
    func showDetail(recordID: UUID) {
        let viewModel = RecordDetailViewModel(
            recordID: recordID,
            repository: dependencies.recordsRepository,
            pasteboard: dependencies.pasteboardGuard
        )
        viewModel.coordinator = self
        detailViewModel = viewModel
        let host = UIHostingController(rootView: RecordDetailView(viewModel: viewModel))
        host.navigationItem.largeTitleDisplayMode = .never
        navigationController.pushViewController(host, animated: true)
    }

    func showEditor(for record: MedicalRecord?) {
        let viewModel = RecordEditorViewModel(record: record, repository: dependencies.recordsRepository)
        viewModel.coordinator = self
        let host = UIHostingController(rootView: RecordEditorView(viewModel: viewModel))
        navigationController.present(host, animated: true)
    }

    func showExport() {
        let viewModel = ExportViewModel(
            repository: dependencies.recordsRepository,
            authenticator: dependencies.authenticator,
            exporter: dependencies.exporter,
            audit: dependencies.auditRepository
        )
        viewModel.coordinator = self
        let host = UIHostingController(rootView: ExportView(viewModel: viewModel))
        if let sheet = host.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        navigationController.present(host, animated: true)
    }

    func showSettings() {
        let settings = SettingsCoordinator(navigationController: navigationController, dependencies: dependencies)
        settings.parentCoordinator = self
        childCoordinators.removeAll { $0 is SettingsCoordinator }
        childCoordinators.append(settings)
        settings.start()
    }

    func didDeleteRecord() {
        navigationController.popToRootViewController(animated: true)
        detailViewModel = nil
        reloadVisibleScreens()
    }
}

extension RecordsCoordinator: RecordEditorNavigating {
    func editorDidSave(_ record: MedicalRecord) {
        navigationController.dismiss(animated: true)
        reloadVisibleScreens()
    }

    func editorDidCancel() {
        navigationController.dismiss(animated: true)
    }
}

extension RecordsCoordinator: ExportNavigating {
    func presentShareSheet(for url: URL, completion: @escaping () -> Void) {
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        activity.completionWithItemsHandler = { _, _, _, _ in
            MainActor.assumeIsolated { completion() }
        }
        let presenter = navigationController.presentedViewController ?? navigationController
        if let popover = activity.popoverPresentationController {
            popover.sourceView = presenter.view
            popover.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
        }
        presenter.present(activity, animated: true)
    }

    func exportDidFinish() {
        navigationController.dismiss(animated: true)
    }
}
