import SwiftUI
import UIKit

/// Covers the app's content when it should not be visible.
///
/// H-PS-02 Workstation use — 45 CFR 164.310(b) (eCFR 2026-12-08):
/// - the app-switcher snapshot is taken after the cover appears, so it shows no records;
/// - while the screen is being recorded, mirrored, or AirPlayed, records are hidden.
@MainActor
final class PrivacyShield {
    private weak var windowScene: UIWindowScene?
    private var coverWindow: UIWindow?
    private var isInactive = false
    private var traitRegistration: (any UITraitChangeRegistration)?

    init(windowScene: UIWindowScene) {
        self.windowScene = windowScene
        traitRegistration = windowScene.registerForTraitChanges([UITraitSceneCaptureState.self]) {
            [weak self] (_: UIWindowScene, _: UITraitCollection) in
            self?.update()
        }
        update()
    }

    var isCovering: Bool { coverWindow != nil }

    /// `true` from `sceneWillResignActive` until `sceneDidBecomeActive`.
    func setInactive(_ inactive: Bool) {
        isInactive = inactive
        update()
    }

    private var isCaptured: Bool {
        windowScene?.traitCollection.sceneCaptureState == .active
    }

    private func update() {
        if isInactive || isCaptured {
            showCover()
        } else {
            hideCover()
        }
    }

    private func showCover() {
        guard coverWindow == nil, let windowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.windowLevel = .alert + 1
        let host = UIHostingController(rootView: PrivacyCoverView(isCaptured: isCaptured))
        window.rootViewController = host
        window.isHidden = false
        coverWindow = window
    }

    private func hideCover() {
        coverWindow?.isHidden = true
        coverWindow = nil
    }
}
