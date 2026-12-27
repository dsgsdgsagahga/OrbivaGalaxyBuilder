import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func sceneDidBecomeActive(_ scene: UIScene) {
        (window?.rootViewController as? ViewController)?.resume()
    }
    func sceneWillResignActive(_ scene: UIScene) {
        (window?.rootViewController as? ViewController)?.suspend()
    }
}
