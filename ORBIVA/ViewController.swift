import SwiftUI
import UIKit

final class ViewController: UIViewController {
    override var prefersStatusBarHidden: Bool { true }
    private let game = Game()
    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        let container = UIHostingController(rootView: GameRoot(game:game))
        container.view.backgroundColor = .black
        addChild(container)
        view.addSubview(container.view)
        container.view.frame = view.bounds
        container.view.autoresizingMask = [.flexibleWidth,.flexibleHeight]
        container.didMove(toParent:self)
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        game.start()
    }
    func resume() { if viewIfLoaded?.window != nil { game.start() } }
    func suspend() { game.stop() }
}
