import UIKit

/// H-PS-03 Device and media controls — 45 CFR 164.310(d) (eCFR 2026-12-08).
///
/// Anything copied inside MedVault is rewritten so it stays on this device (no Universal Clipboard)
/// and expires after two minutes.
@MainActor
final class PasteboardGuard {
    static let expiry: TimeInterval = 120

    private let pasteboard: UIPasteboard
    private var observer: NSObjectProtocol?
    private var lastRewrittenChangeCount: Int?

    init(pasteboard: UIPasteboard = .general) {
        self.pasteboard = pasteboard
    }

    func start() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: UIPasteboard.changedNotification,
            object: pasteboard,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.restrictCurrentContents() }
        }
    }

    func stop() {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
    }

    /// Copies text with the restricted options directly.
    func copy(_ text: String) {
        setRestricted([[UIPasteboard.typeAutomatic: text]])
    }

    private func restrictCurrentContents() {
        // Skip the change notification caused by our own rewrite.
        guard pasteboard.changeCount != lastRewrittenChangeCount else { return }
        let items = pasteboard.items
        guard !items.isEmpty else { return }
        setRestricted(items)
    }

    private func setRestricted(_ items: [[String: Any]]) {
        pasteboard.setItems(items, options: [
            .localOnly: true,
            .expirationDate: Date().addingTimeInterval(Self.expiry),
        ])
        lastRewrittenChangeCount = pasteboard.changeCount
    }
}
