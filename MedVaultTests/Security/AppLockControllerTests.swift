import XCTest
@testable import MedVault

/// H-TS-02 automatic logoff, H-TS-07 authentication, H-PS-01 passcode required, H-AS-02 failed unlocks.
@MainActor
final class AppLockControllerTests: XCTestCase {
    private var clock = Date(timeIntervalSince1970: 1_000_000)
    private var authenticator: StubDeviceAuthenticator!
    private var audit: MockAuditRepository!
    private var sut: AppLockController!
    private var lockChanges: [Bool] = []

    override func setUp() async throws {
        authenticator = StubDeviceAuthenticator()
        audit = MockAuditRepository()
        sut = AppLockController(authenticator: authenticator, auditRepository: audit, now: { [unowned self] in clock })
        sut.onLockStateChange = { [unowned self] in lockChanges.append($0) }
    }

    func test_initialState_isLocked() {
        XCTAssertTrue(sut.isLocked)
    }

    func test_defaultTimeout_isFiveMinutes() {
        XCTAssertEqual(AppLockController.defaultInactivityTimeout, 300)
    }

    func test_unlock_success_unlocksAndAudits() async throws {
        try await sut.unlock()

        XCTAssertFalse(sut.isLocked)
        XCTAssertEqual(lockChanges, [false])
        XCTAssertEqual(audit.actions, [.unlocked])
        XCTAssertEqual(authenticator.authenticateCallCount, 1)
    }

    func test_unlock_failure_staysLockedAndLogsSecurityEvent() async {
        authenticator.result = .failure(.authenticationFailed)

        await XCTAssertThrowsErrorAsync(try await sut.unlock(), .authenticationFailed)

        XCTAssertTrue(sut.isLocked)
        XCTAssertEqual(audit.actions, [.unlockFailed])
        XCTAssertTrue(lockChanges.isEmpty)
    }

    func test_unlock_cancelled_staysLockedWithoutFailureEvent() async {
        authenticator.result = .failure(.authenticationCancelled)

        await XCTAssertThrowsErrorAsync(try await sut.unlock(), .authenticationCancelled)

        XCTAssertTrue(sut.isLocked)
        XCTAssertTrue(audit.events.isEmpty)
    }

    func test_unlock_withoutDevicePasscode_isRefused() async {
        authenticator.isPasscodeSet = false

        await XCTAssertThrowsErrorAsync(try await sut.unlock(), .passcodeNotSet)

        XCTAssertTrue(sut.isLocked)
        XCTAssertEqual(authenticator.authenticateCallCount, 0)
    }

    func test_inactivity_justUnderTimeout_staysUnlocked() async throws {
        try await sut.unlock()
        clock.addTimeInterval(299)

        sut.checkInactivity()

        XCTAssertFalse(sut.isLocked)
    }

    func test_inactivity_atTimeout_locks() async throws {
        try await sut.unlock()
        clock.addTimeInterval(300)

        sut.checkInactivity()

        XCTAssertTrue(sut.isLocked)
        XCTAssertEqual(lockChanges, [false, true])
    }

    func test_recordActivity_resetsInactivityTimer() async throws {
        try await sut.unlock()
        clock.addTimeInterval(200)
        sut.recordActivity()
        clock.addTimeInterval(200)

        sut.checkInactivity()

        XCTAssertFalse(sut.isLocked, "400 s since unlock but only 200 s since last activity")
    }

    func test_enteringBackground_locksImmediately() async throws {
        try await sut.unlock()

        sut.appDidEnterBackground()

        XCTAssertTrue(sut.isLocked)
        XCTAssertEqual(lockChanges, [false, true])
    }

    func test_lock_whenAlreadyLocked_doesNotNotify() {
        sut.lock()

        XCTAssertTrue(lockChanges.isEmpty)
    }
}

@MainActor
func XCTAssertThrowsErrorAsync<T>(
    _ expression: @autoclosure () async throws -> T,
    _ expected: AppError,
    file: StaticString = #filePath,
    line: UInt = #line
) async {
    do {
        _ = try await expression()
        XCTFail("Expected \(expected) to be thrown", file: file, line: line)
    } catch {
        XCTAssertEqual(error as? AppError, expected, file: file, line: line)
    }
}
