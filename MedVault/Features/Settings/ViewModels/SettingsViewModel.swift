import Foundation
import Observation

@MainActor
protocol SettingsNavigating: AnyObject {
    func showActivityLog()
    func showPrivacyNotice()
}

@MainActor
@Observable
final class SettingsViewModel {
    private(set) var isErasing = false
    private(set) var errorMessage: String?

    weak var coordinator: SettingsNavigating?
    let autoLockMinutes: Int
    private let eraser: DataErasing
    private let lockController: AppLockController

    init(eraser: DataErasing, lockController: AppLockController) {
        self.eraser = eraser
        self.lockController = lockController
        self.autoLockMinutes = Int(lockController.inactivityTimeout / 60)
    }

    func openActivityLog() { coordinator?.showActivityLog() }
    func openPrivacyNotice() { coordinator?.showPrivacyNotice() }

    /// Wipes everything, then locks so every screen is rebuilt from an empty store.
    func eraseAllData() async {
        isErasing = true
        defer { isErasing = false }
        do {
            try await eraser.eraseAll()
            errorMessage = nil
            lockController.lock()
        } catch let error as AppError {
            errorMessage = error.userMessage
        } catch {
            errorMessage = AppError.unknown.userMessage
        }
    }

    func clearError() { errorMessage = nil }
}
