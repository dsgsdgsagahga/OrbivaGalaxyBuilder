import SwiftUI
import UIKit

final class ViewController: UIViewController {
    override var prefersStatusBarHidden: Bool { true }
    private let game = Game()
    private let startup = StartupViewModel.live()
    let orientation = BrowserOrientation()
    private var gameVisible = false

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        let root = LaunchScreen(game: game, startup: startup) { [weak self] visible in
            guard let self else { return }
            self.gameVisible = visible
            if visible { self.resume() } else { self.game.stop() }
        }.environmentObject(orientation)
        let container = UIHostingController(rootView: root)
        container.view.backgroundColor = .black
        addChild(container)
        view.addSubview(container.view)
        container.view.frame = view.bounds
        container.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.didMove(toParent: self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if let delegate = view.window?.windowScene?.delegate as? SceneDelegate {
            delegate.orientation.window = view.window
            delegate.orientation.setBrowserVisible(delegate.orientation.allowed != .portrait)
        }
        resume()
    }

    func resume() {
        if gameVisible, viewIfLoaded?.window != nil,
           view.window?.windowScene?.activationState == .foregroundActive { game.start() }
    }
    func suspend() { if gameVisible { game.stop() } }
}

private struct LaunchScreen: View {
    @ObservedObject var game: Game
    @ObservedObject var startup: StartupViewModel
    let gameVisibilityChanged: (Bool) -> Void

    var body: some View {
        Group {
            switch startup.route {
            case .loading:
                ZStack { Color.deep.ignoresSafeArea(); ProgressView().tint(.aqua) }
            case .game:
                GameRoot(game: game)
                    .onAppear { gameVisibilityChanged(true) }
                    .onDisappear { gameVisibilityChanged(false) }
            case .content(let url):
                BrowserScreen(mode: .automatic(url), exit: startup.openGame)
            }
        }
        .task { await startup.start() }
    }
}
