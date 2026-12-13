import HotwireNative
import UIKit

final class AppCoordinator: NSObject {
    private enum State {
        case authentication
        case main
    }

    private weak var window: UIWindow?
    private var state: State?
    private var authenticationNavigator: Navigator?

    init(window: UIWindow) {
        self.window = window
    }

    func start() {
        showAuthentication(animated: false)
    }

    private func showAuthentication(animated: Bool = true) {
        guard state != .authentication else { return }

        state = .authentication
        let navigator = Navigator(
            configuration: .init(
                name: "authentication",
                startLocation: AppConfiguration.authenticationURL
            ),
            delegate: self
        )
        authenticationNavigator = navigator

        setRootViewController(navigator.rootViewController, animated: animated)
        navigator.start()
    }

    private func showMain() {
        guard state != .main else { return }

        state = .main
        let tabBarController = BottomTabBarController(
            navigatorDelegate: self,
            lazyLoadTabs: true
        )
        tabBarController.configureTabs()

        setRootViewController(tabBarController, animated: true)
        authenticationNavigator = nil
    }

    private func setRootViewController(_ viewController: UIViewController, animated: Bool) {
        guard let window else { return }

        if animated {
            UIView.transition(
                with: window,
                duration: 0.25,
                options: .transitionCrossDissolve
            ) {
                window.rootViewController = viewController
            }
        } else {
            window.rootViewController = viewController
        }
    }
}

extension AppCoordinator: NavigatorDelegate {
    func visitableDidFailRequest(_ visitable: Visitable, error: HotwireNativeError, retryHandler: RetryBlock?) {
        let page = visitable.visitableViewController
        // HTTPエラーでは通常の戻る操作を使い、戻る先がない画面には再試行を残す。
        let canGoBack = page.navigationController?.viewControllers.first.map { $0 !== page } ?? false
        let hideRetry = error.statusCode != nil && canGoBack
        page.showRequestError(error, retryHandler: hideRetry ? nil : retryHandler)
    }

    func handle(proposal: VisitProposal, from navigator: Navigator) -> ProposalResult {
        if state == .main && proposal.url.matches(AppConfiguration.signInURL) {
            DispatchQueue.main.async { [weak self] in
                self?.showAuthentication()
            }
            return .reject
        }

        return .accept
    }

    func requestDidFinish(at url: URL) {
        guard state == .authentication,
              url.matches(AppConfiguration.authenticationURL),
              let finalURL = authenticationNavigator?.session.webView.url,
              finalURL.matches(AppConfiguration.authenticationURL) else { return }

        showMain()
    }
}

private extension URL {
    func matches(_ other: URL) -> Bool {
        scheme == other.scheme &&
            host == other.host &&
            port == other.port &&
            normalizedPath == other.normalizedPath
    }

    var normalizedPath: String {
        if path.isEmpty {
            return "/"
        } else if path.count > 1 && path.hasSuffix("/") {
            return String(path.dropLast())
        } else {
            return path
        }
    }
}
