import Foundation
import SwiftData

/// Composition root. Built once per scene and passed down through coordinators.
@MainActor
struct Dependencies {
    let modelContainer: ModelContainer
    let keyStore: KeyStoring
    let authenticator: DeviceAuthenticating
    let auditRepository: AuditRepositoryProtocol
    let recordsRepository: RecordsRepositoryProtocol
    let exporter: RecordExporting
    let eraser: DataErasing
    let lockController: AppLockController
    let pasteboardGuard: PasteboardGuard

    init(
        modelContainer: ModelContainer,
        keyStore: KeyStoring,
        authenticator: DeviceAuthenticating,
        exporter: RecordExporting = RecordPDFExporter(),
        inactivityTimeout: TimeInterval = AppLockController.defaultInactivityTimeout
    ) {
        let context = modelContainer.mainContext
        let cipher = AESGCMRecordCipher(keyStore: keyStore)
        let audit = AuditRepository(dataSource: AuditLocalDataSource(context: context), cipher: cipher)
        let records = RecordsRepository(dataSource: RecordLocalDataSource(context: context), cipher: cipher, audit: audit)
        self.modelContainer = modelContainer
        self.keyStore = keyStore
        self.authenticator = authenticator
        self.auditRepository = audit
        self.recordsRepository = records
        self.exporter = exporter
        self.eraser = DataEraser(recordsRepository: records, auditRepository: audit, exporter: exporter, keyStore: keyStore)
        self.lockController = AppLockController(
            authenticator: authenticator,
            auditRepository: audit,
            inactivityTimeout: inactivityTimeout
        )
        self.pasteboardGuard = PasteboardGuard()
    }

    /// Real store, Keychain key, and LocalAuthentication.
    static func live() throws -> Dependencies {
        Dependencies(
            modelContainer: try PersistenceManager.makeContainer(),
            keyStore: KeychainKeyStore(),
            authenticator: LocalDeviceAuthenticator()
        )
    }

    static func make(arguments: [String] = ProcessInfo.processInfo.arguments) throws -> Dependencies {
        #if DEBUG
        if arguments.contains("-ui-testing") {
            return try uiTesting(passcodeSet: !arguments.contains("-ui-testing-no-passcode"))
        }
        #endif
        return try live()
    }

    #if DEBUG
    /// In-memory store, in-memory key, and a stub authenticator. Compiled out of Release builds,
    /// so it can never bypass authentication in a shipped app.
    static func uiTesting(passcodeSet: Bool = true) throws -> Dependencies {
        Dependencies(
            modelContainer: try PersistenceManager.makeContainer(inMemory: true),
            keyStore: InMemoryKeyStore(),
            authenticator: StubDeviceAuthenticator(isPasscodeSet: passcodeSet)
        )
    }
    #endif
}
