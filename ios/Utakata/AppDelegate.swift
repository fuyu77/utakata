import HotwireNative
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
        Hotwire.config.makeCustomErrorView = { RequestErrorView(error: $0, handler: $1) }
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

private final class UtakataWebViewController: HotwireWebViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        // WebViewが表示されるまでの背景も紙面と同じ白にする。
        view.backgroundColor = .white
    }
}
