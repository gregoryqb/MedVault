import Foundation
import LocalAuthentication

/// Verifies that the person holding the phone is the device owner.
protocol DeviceAuthenticating: Sendable {
    /// H-PS-01 (45 CFR 164.310(c)): MedVault refuses to store records unless the device has a passcode.
    var isPasscodeSet: Bool { get }
    func authenticate(reason: String) async throws
}

/// H-TS-07 Person or entity authentication — 45 CFR 164.312(d) (eCFR 2026-12-08).
/// Uses `.deviceOwnerAuthentication`: Face ID / Touch ID with passcode fallback.
struct LocalDeviceAuthenticator: DeviceAuthenticating {
    var isPasscodeSet: Bool {
        var error: NSError?
        return LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)
    }

    func authenticate(reason: String) async throws {
        let context = LAContext()
        context.localizedCancelTitle = String(localized: "Cancel")
        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            throw AppError.passcodeNotSet
        }
        do {
            let success = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
            guard success else { throw AppError.authenticationFailed }
        } catch let error as LAError {
            switch error.code {
            case .userCancel, .appCancel, .systemCancel:
                throw AppError.authenticationCancelled
            case .passcodeNotSet:
                throw AppError.passcodeNotSet
            default:
                throw AppError.authenticationFailed
            }
        } catch let error as AppError {
            throw error
        } catch {
            throw AppError.authenticationFailed
        }
    }
}

#if DEBUG
/// Test double used by unit tests and `-ui-testing` launches. Compiled out of Release, so it can
/// never bypass authentication in a shipped app.
final class StubDeviceAuthenticator: DeviceAuthenticating, @unchecked Sendable {
    var isPasscodeSet: Bool
    var result: Result<Void, AppError>
    private(set) var authenticateCallCount = 0

    init(isPasscodeSet: Bool = true, result: Result<Void, AppError> = .success(())) {
        self.isPasscodeSet = isPasscodeSet
        self.result = result
    }

    func authenticate(reason: String) async throws {
        authenticateCallCount += 1
        try result.get()
    }
}
#endif
