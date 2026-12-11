import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func sceneDidBecomeActive(_ scene: UIScene) {
        AircraftStore.shared.startUpdates()
    }

    func sceneWillResignActive(_ scene: UIScene) {
        AircraftStore.shared.stopUpdates()
    }
}
