import UIKit
import SwiftUI
import Combine


final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private let fallbackOrientation = BrowserOrientation()
    var orientation: BrowserOrientation {
        (window?.rootViewController as? ViewController)?.orientation ?? fallbackOrientation
    }
    func sceneDidBecomeActive(_ scene: UIScene) {
        (window?.rootViewController as? ViewController)?.resume()
    }
    func sceneWillResignActive(_ scene: UIScene) {
        (window?.rootViewController as? ViewController)?.suspend()
    }
    func sceneDidEnterBackground(_ scene: UIScene) {
        ContentSession.shared.saveForBackground()
    }
}

@MainActor
final class BrowserOrientation: ObservableObject {
    weak var window: UIWindow?
    private(set) var allowed: UIInterfaceOrientationMask = .portrait

    func setBrowserVisible(_ visible: Bool) {
        allowed = visible ? .allButUpsideDown : .portrait
        var current = window?.rootViewController
        while let controller = current {
            controller.setNeedsUpdateOfSupportedInterfaceOrientations()
            current = controller.presentedViewController
        }
        if !visible {
            window?.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait))
        }
    }
}
