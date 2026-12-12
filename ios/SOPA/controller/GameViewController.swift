import SwiftUI
import UIKit

final class GameViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        guard let app = UIApplication.shared.delegate as? AppDelegate else { return }
        let levels = LevelServiceImpl(appDelegate: app)
        levels.updateLevelInfos()
        let root = SopaView(session: GameSession(levels: levels))
        let host = UIHostingController(rootView: root)
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.view.backgroundColor = UIColor(Palette(.classic).cream)
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }

    override var prefersStatusBarHidden: Bool { true }
}
