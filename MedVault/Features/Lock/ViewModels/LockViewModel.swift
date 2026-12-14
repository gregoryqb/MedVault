import Foundation
import Observation

@MainActor
@Observable
final class LockViewModel {
    enum State: Equatable {
        case idle
        case authenticating
        case passcodeRequired
        case failed(String)
    }

    private(set) var state: State = .idle
    private let lockController: AppLockController

    init(lockController: AppLockController) {
        self.lockController = lockController
        if !lockController.isPasscodeSet { state = .passcodeRequired }
    }

    func unlock() async {
        guard state != .authenticating else { return }
        guard lockController.isPasscodeSet else {
            state = .passcodeRequired
            return
        }
        state = .authenticating
        do {
            try await lockController.unlock()
            state = .idle
        } catch AppError.authenticationCancelled {
            state = .idle
        } catch AppError.passcodeNotSet {
            state = .passcodeRequired
        } catch let error as AppError {
            state = .failed(error.userMessage)
        } catch {
            state = .failed(AppError.unknown.userMessage)
        }
    }

    /// Re-checks after the user returns from setting a passcode.
    func refreshPasscodeState() {
        if lockController.isPasscodeSet {
            if state == .passcodeRequired { state = .idle }
        } else {
            state = .passcodeRequired
        }
    }
}
