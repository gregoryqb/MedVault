import Foundation

/// Owns the locked / unlocked state of the app.
///
/// H-TS-02 Automatic logoff — 45 CFR 164.312(a)(2)(iii) "terminate an electronic session after a
/// predetermined time of inactivity" (eCFR 2026-12-08). The predetermined time is 5 minutes, an
/// organisation-chosen value recorded in hipaa-compliance.md. The app also locks immediately when it
/// goes to the background. Locking tears down every screen, so decrypted records leave memory.
@MainActor
final class AppLockController {
    static let defaultInactivityTimeout: TimeInterval = 5 * 60

    private(set) var isLocked = true
    let inactivityTimeout: TimeInterval

    /// Called whenever `isLocked` changes.
    var onLockStateChange: ((Bool) -> Void)?

    private let authenticator: DeviceAuthenticating
    private let auditRepository: AuditRepositoryProtocol
    private let now: () -> Date
    private var lastActivity: Date
    private var timer: Timer?

    init(
        authenticator: DeviceAuthenticating,
        auditRepository: AuditRepositoryProtocol,
        inactivityTimeout: TimeInterval = AppLockController.defaultInactivityTimeout,
        now: @escaping () -> Date = Date.init
    ) {
        self.authenticator = authenticator
        self.auditRepository = auditRepository
        self.inactivityTimeout = inactivityTimeout
        self.now = now
        self.lastActivity = now()
    }

    var isPasscodeSet: Bool { authenticator.isPasscodeSet }

    func unlock() async throws {
        guard authenticator.isPasscodeSet else { throw AppError.passcodeNotSet }
        do {
            try await authenticator.authenticate(reason: String(localized: "Unlock your medical records"))
        } catch AppError.authenticationCancelled {
            throw AppError.authenticationCancelled
        } catch {
            // H-AS-02: failed unlocks are security events.
            try? await auditRepository.log(AuditEvent(action: .unlockFailed))
            throw error
        }
        lastActivity = now()
        isLocked = false
        try? await auditRepository.log(AuditEvent(action: .unlocked))
        startTimer()
        onLockStateChange?(false)
    }

    func lock() {
        guard !isLocked else { return }
        isLocked = true
        stopTimer()
        onLockStateChange?(true)
        Task { try? await auditRepository.log(AuditEvent(action: .locked)) }
    }

    /// Any touch or key press in the app resets the inactivity timer.
    func recordActivity() {
        lastActivity = now()
    }

    /// Locks if the inactivity timeout has passed. Called by the timer and on foreground.
    func checkInactivity() {
        guard !isLocked else { return }
        if now().timeIntervalSince(lastActivity) >= inactivityTimeout {
            lock()
        }
    }

    func appDidEnterBackground() {
        lock()
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkInactivity() }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
