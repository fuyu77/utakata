import HotwireNative
import SafariServices
import UIKit
import WebKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        configureHotwire()
        return true
    }

    private func configureHotwire() {
        Hotwire.config.applicationUserAgentPrefix = "Utakata"
        Hotwire.config.showDoneButtonOnModals = true
        Hotwire.config.defaultViewController = { UtakataWebViewController(url: $0) }
        Hotwire.registerRouteDecisionHandlers([
            AppNavigationRouteDecisionHandler(),
            UtakataSafariHandler(),
            SystemNavigationRouteDecisionHandler()
        ])
        let makeWebView = Hotwire.config.makeCustomWebView
        Hotwire.config.makeCustomWebView = { configuration in
            configuration.userContentController.addUserScript(
                WKUserScript(source: Self.preserveListPosition, injectionTime: .atDocumentStart, forMainFrameOnly: true)
            )
            return makeWebView(configuration)
        }

#if DEBUG
        Hotwire.config.debugLoggingEnabled = true
#endif

        guard let localConfigurationURL = Bundle.main.url(
            forResource: "ios_v1",
            withExtension: "json"
        ) else {
            assertionFailure("ios_v1.json is missing from the app bundle")
            return
        }

        Hotwire.loadPathConfiguration(from: [
            .file(localConfigurationURL),
            .server(AppConfiguration.remotePathConfigurationURL)
        ])
    }

    // 縦書き一覧の横位置とページの縦位置を同じスナップショットに記録する。
    // Turbo自身のスクロール処理が終わる turbo:load で復元する。
    private static let preserveListPosition = """
        document.addEventListener("turbo:before-cache", () => {
            const list = document.querySelector(".tanka-index");
            if (!list) return;
            list.dataset.scrollLeft = list.scrollLeft;
            list.dataset.pageY = window.scrollY;
        });
        document.addEventListener("turbo:load", () => {
            const list = document.querySelector(".tanka-index[data-scroll-left]");
            if (!list) return;
            list.scrollLeft = Number(list.dataset.scrollLeft);
            window.scrollTo(0, Number(list.dataset.pageY));
            delete list.dataset.scrollLeft;
            delete list.dataset.pageY;
        });
        """
}

private struct UtakataSafariHandler: RouteDecisionHandler {
    let name = "utakata-safari"
    private let safari = SafariViewControllerRouteDecisionHandler()

    func matches(proposal: VisitProposal, configuration: Navigator.Configuration) -> Bool {
        safari.matches(proposal: proposal, configuration: configuration)
    }

    func handle(
        proposal: VisitProposal,
        configuration: Navigator.Configuration,
        navigator: Navigating
    ) -> Router.Decision {
        let url = proposal.url
        Task { @MainActor in
            let presenter = navigator.activeNavigationController
            guard let scene = presenter.viewIfLoaded?.window?.windowScene else { return }

            // 対応アプリを優先し、開けない場合はSafari標準の全画面遷移を使う。
            let options = UIScene.OpenExternalURLOptions()
            options.universalLinksOnly = true
            if await scene.open(url, options: options) { return }

            guard presenter.viewIfLoaded?.window != nil, presenter.presentedViewController == nil else { return }
            let browser = SFSafariViewController(url: url)
            browser.preferredControlTintColor = .tintColor
            presenter.present(browser, animated: true)
        }
        return .cancel
    }
}

private final class UtakataWebViewController: HotwireWebViewController {
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard let webView = visitableView.webView else { return }

        // タブの初回表示でWebViewの下側の余白がまだ0の場合も、画面側の値でsvhを決める。
        let insets = view.safeAreaInsets
        guard webView.maximumViewportInset != insets else { return }
        webView.setMinimumViewportInset(.zero, maximumViewportInset: insets)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // WebViewが表示されるまでの背景も紙面と同じ白にする。
        view.backgroundColor = .white
    }
}
