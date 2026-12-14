import SwiftUI
import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var dependencies: Dependencies?
    private var appCoordinator: AppCoordinator?
    private var privacyShield: PrivacyShield?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = ActivityTrackingWindow(windowScene: windowScene)
        self.window = window

        do {
            let dependencies = try Dependencies.make()
            self.dependencies = dependencies
            window.onActivity = { [weak lockController = dependencies.lockController] in
                lockController?.recordActivity()
            }
            let navigationController = UINavigationController()
            let coordinator = AppCoordinator(navigationController: navigationController, dependencies: dependencies)
            appCoordinator = coordinator
            window.rootViewController = navigationController
            coordinator.start()
            dependencies.pasteboardGuard.start()
        } catch {
            // The store could not be opened (for example, the device is locked during a background
            // launch). Show a neutral message; nothing is read or written.
            window.rootViewController = UIHostingController(rootView: StartupErrorView())
        }

        window.makeKeyAndVisible()
        privacyShield = PrivacyShield(windowScene: windowScene)
    }

    func sceneWillResignActive(_ scene: UIScene) {
        privacyShield?.setInactive(true)
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        privacyShield?.setInactive(false)
        dependencies?.lockController.checkInactivity()
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        dependencies?.lockController.appDidEnterBackground()
    }
}

private struct StartupErrorView: View {
    var body: some View {
        ContentUnavailableView(
            "MedVault can't open",
            systemImage: "lock.trianglebadge.exclamationmark",
            description: Text("Unlock your iPhone, then close and reopen MedVault.")
        )
    }
}
