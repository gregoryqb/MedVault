import UIKit

/// Root window that reports every touch and key press, so the inactivity timer (H-TS-02)
/// measures real user activity across all screens.
final class ActivityTrackingWindow: UIWindow {
    var onActivity: (() -> Void)?

    override func sendEvent(_ event: UIEvent) {
        if event.type == .touches || event.type == .presses {
            onActivity?()
        }
        super.sendEvent(event)
    }
}
