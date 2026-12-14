import XCTest
@testable import MedVault

@MainActor
final class RecordsRepositoryTests: XCTestCase {
    private var stack: TestStack!
    private var clock = Date(timeIntervalSince1970: 1_800_000_000)

    override func setUp() async throws {
        stack = try TestStack(now: { [unowned self] in clock })
    }

    func test_save_thenFetchAll_returnsDecryptedRecord() async throws {
        let record = MedicalRecord.fixture()

        try await stack.records.save(record)
        let result = try await stack.records.fetchAll()

        XCTAssertEqual(result.records.count, 1)
        XCTAssertEqual(result.records.first?.title, record.title)
        XCTAssertEqual(result.records.first?.notes, record.notes)
        XCTAssertEqual(result.records.first?.updatedAt, clock)
        XCTAssertEqual(result.unreadableCount, 0)
    }

    func test_save_storesNoPlaintextHealthData() async throws {
        let record = MedicalRecord.fixture(title: "Penicillin allergy", provider: "Dr. Okafor", notes: "Hives")

        try await stack.records.save(record)

        let payload = try XCTUnwrap(stack.recordDataSource.record(id: record.id)?.payload)
        for value in ["Penicillin", "Okafor", "Hives", "visit"] {
            XCTAssertNil(payload.range(of: Data(value.utf8)), "\(value) found in plaintext")
        }
    }

    func test_save_newThenExisting_auditsCreateThenUpdate() async throws {
        var record = MedicalRecord.fixture()
        try await stack.records.save(record)
        record.notes = "Updated"
        try await stack.records.save(record)

        let actions = try await stack.audit.recent(limit: 10).map(\.action)
        XCTAssertEqual(Set(actions), [.recordCreated, .recordUpdated])
        let notes = try await stack.records.fetchAll().records.map(\.notes)
        XCTAssertEqual(notes, ["Updated"])
    }

    func test_save_withBlankTitle_throwsValidation() async {
        await XCTAssertThrowsErrorAsync(
            try await stack.records.save(.fixture(title: "   ")),
            .validation(String(localized: "Enter a title for the record."))
        )
    }

    func test_fetchAll_sortsNewestDateFirst() async throws {
        try await stack.records.save(.fixture(title: "Old", date: Date(timeIntervalSince1970: 1)))
        try await stack.records.save(.fixture(title: "New", date: Date(timeIntervalSince1970: 2)))

        let titles = try await stack.records.fetchAll().records.map(\.title)
        XCTAssertEqual(titles, ["New", "Old"])
    }

    func test_fetchAll_withTamperedPayload_hidesRecordAndAuditsIntegrityFailure() async throws {
        let good = MedicalRecord.fixture(title: "Good")
        let bad = MedicalRecord.fixture(title: "Bad")
        try await stack.records.save(good)
        try await stack.records.save(bad)
        let stored = try XCTUnwrap(stack.recordDataSource.record(id: bad.id))
        var payload = stored.payload
        payload[payload.count - 1] ^= 0xFF
        try stack.recordDataSource.upsert(id: bad.id, payload: payload)

        let result = try await stack.records.fetchAll()

        XCTAssertEqual(result.records.map(\.title), ["Good"])
        XCTAssertEqual(result.unreadableCount, 1)
        let events = try await stack.audit.recent(limit: 10)
        XCTAssertTrue(events.contains { $0.action == .integrityFailure && $0.recordID == bad.id })
    }

    func test_fetchAll_withPayloadCopiedOntoAnotherRecord_failsIntegrity() async throws {
        let first = MedicalRecord.fixture(title: "First")
        let second = MedicalRecord.fixture(title: "Second")
        try await stack.records.save(first)
        try await stack.records.save(second)
        let firstPayload = try XCTUnwrap(stack.recordDataSource.record(id: first.id)?.payload)
        try stack.recordDataSource.upsert(id: second.id, payload: firstPayload)

        let result = try await stack.records.fetchAll()

        XCTAssertEqual(result.records.map(\.title), ["First"])
        XCTAssertEqual(result.unreadableCount, 1)
    }

    func test_fetchByID_returnsRecordAndAuditsView() async throws {
        let record = MedicalRecord.fixture()
        try await stack.records.save(record)

        let fetched = try await stack.records.fetch(id: record.id)

        XCTAssertEqual(fetched.id, record.id)
        let events = try await stack.audit.recent(limit: 10)
        XCTAssertTrue(events.contains { $0.action == .recordViewed && $0.recordID == record.id })
    }

    func test_delete_removesRecordAndAudits() async throws {
        let record = MedicalRecord.fixture()
        try await stack.records.save(record)

        try await stack.records.delete(id: record.id)

        let remaining = try await stack.records.fetchAll().records
        XCTAssertTrue(remaining.isEmpty)
        let events = try await stack.audit.recent(limit: 10)
        XCTAssertTrue(events.contains { $0.action == .recordDeleted && $0.recordID == record.id })
    }
}

@MainActor
final class AuditRepositoryTests: XCTestCase {
    func test_recent_returnsNewestFirst() async throws {
        let stack = try TestStack()
        try await stack.audit.log(AuditEvent(action: .unlocked, timestamp: Date(timeIntervalSince1970: 1)))
        try await stack.audit.log(AuditEvent(action: .exported, count: 3, timestamp: Date(timeIntervalSince1970: 2)))

        let events = try await stack.audit.recent(limit: 10)

        XCTAssertEqual(events.map(\.action), [.exported, .unlocked])
        XCTAssertEqual(events.first?.count, 3)
    }

    func test_storedEvent_isEncrypted() async throws {
        let stack = try TestStack()
        let recordID = UUID()
        try await stack.audit.log(AuditEvent(action: .recordViewed, recordID: recordID))

        let stored = try XCTUnwrap(AuditLocalDataSource(context: stack.container.mainContext).recent(limit: 1).first)

        XCTAssertNil(stored.payload.range(of: Data("recordViewed".utf8)))
        XCTAssertNil(stored.payload.range(of: Data(recordID.uuidString.utf8)))
    }
}
