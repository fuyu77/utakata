import HotwireNative
import UIKit

final class BottomTabBarController: HotwireTabBarController {
    private weak var notificationNavigation: UINavigationController?
    private let originalDelegates = NSMapTable<UIGestureRecognizer, UIGestureRecognizerDelegate>.weakToWeakObjects()
    private let barContentHeight: CGFloat = 59
    private let barBackground = UIView()
    private let pencil = UIImageView(image: UIImage(named: "Lucide-pencil"))
    private let buttonStack = UIStackView()
    private var tabButtons: [UIButton] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        setupBottomBar()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        view.bringSubviewToFront(barBackground)

        // 原案の表示幅366ptに対する比率で、青い円と鉛筆を一緒に拡大する。
        // 横向きや大画面でもバーに収まるよう、直径は43〜48ptに制限する。
        let scale = min(48.0 / 43, max(1, view.safeAreaLayoutGuide.layoutFrame.width / 366))
        pencil.transform = CGAffineTransform(scaleX: scale, y: scale)
    }

    func configureTabs() {
        let featured = HotwireTab(
            id: "featured", title: "注目", image: UIImage(named: "Lucide-heart"), url: AppConfiguration.rootURL
        )
        let recent = HotwireTab(
            id: "recent", title: "新着", image: UIImage(named: "Lucide-clock-3"), url: AppConfiguration.url(path: "tanka")
        )
        let notifications = HotwireTab(
            id: "notifications", title: "通知", image: UIImage(named: "Lucide-bell"),
            url: AppConfiguration.url(path: "notifications")
        )
        let items = [featured, recent, notifications]
        load(items)
        notificationNavigation = navigator(for: notifications)?.rootViewController
        if #available(iOS 18.0, *) {
            setTabBarHidden(true, animated: false)
        } else {
            tabBar.isHidden = true
        }

        for item in items {
            guard let navigation = navigator(for: item)?.rootViewController else { continue }
            navigation.additionalSafeAreaInsets.bottom = barContentHeight
            navigation.delegate = self
            if item.id == featured.id || item.id == recent.id {
                navigation.setNavigationBarHidden(true, animated: false)
            }
        }

        // 投稿とメニューは現在のタブ上で開き、独立した履歴を持たない。
        tabButtons = items.enumerated().map { index, item in
            let button = makeButton(title: item.title, image: item.image)
            button.tag = index
            button.addTarget(self, action: #selector(selectTab(_:)), for: .touchUpInside)
            return button
        }
        tabButtons.forEach(buttonStack.addArrangedSubview)
        buttonStack.insertArrangedSubview(makeComposeButton(), at: 2)

        let menu = makeButton(title: "メニュー", image: UIImage(named: "Lucide-menu"))
        menu.addTarget(self, action: #selector(showMenu), for: .touchUpInside)
        buttonStack.addArrangedSubview(menu)
        updateSelection()
    }

    private func setupBottomBar() {
        barBackground.translatesAutoresizingMaskIntoConstraints = false
        barBackground.backgroundColor = .white
        view.addSubview(barBackground)

        let separator = UIView()
        separator.translatesAutoresizingMaskIntoConstraints = false
        separator.backgroundColor = UIColor(white: 237 / 255, alpha: 1)
        barBackground.addSubview(separator)

        buttonStack.translatesAutoresizingMaskIntoConstraints = false
        buttonStack.distribution = .fillEqually
        barBackground.addSubview(buttonStack)

        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            barBackground.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            barBackground.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            barBackground.topAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -barContentHeight),
            barBackground.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            separator.leadingAnchor.constraint(equalTo: barBackground.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: barBackground.trailingAnchor),
            separator.topAnchor.constraint(equalTo: barBackground.topAnchor),
            separator.heightAnchor.constraint(equalToConstant: 1),

            buttonStack.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 5),
            buttonStack.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -5),
            buttonStack.topAnchor.constraint(equalTo: separator.bottomAnchor),
            buttonStack.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor)
        ])
    }

    private func makeButton(title: String, image: UIImage?) -> UIButton {
        var config = UIButton.Configuration.plain()
        config.image = image
        config.imagePlacement = .top
        config.imagePadding = 3
        config.contentInsets = .zero
        config.title = title
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var result = attributes
            result.font = .systemFont(ofSize: 11)
            return result
        }
        let button = UIButton(configuration: config)
        button.tintColor = .utakataGray
        return button
    }

    private func makeComposeButton() -> UIButton {
        let button = UIButton(type: .system)
        pencil.contentMode = .center
        pencil.tintColor = .white
        pencil.backgroundColor = .utakataBlue
        pencil.layer.cornerRadius = 21.5
        pencil.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(pencil)
        NSLayoutConstraint.activate([
            pencil.centerXAnchor.constraint(equalTo: button.centerXAnchor),
            pencil.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            pencil.widthAnchor.constraint(equalToConstant: 43),
            pencil.heightAnchor.constraint(equalToConstant: 43)
        ])
        button.accessibilityLabel = "短歌を詠む"
        button.addTarget(self, action: #selector(composePost), for: .touchUpInside)
        return button
    }

    @objc private func selectTab(_ sender: UIButton) {
        guard presentedViewController == nil, activeNavigator.rootViewController.transitionCoordinator == nil else {
            return
        }
        if sender.tag == selectedIndex {
            reselectTab()
            return
        }

        if #available(iOS 18.0, *) {
            selectedTab = tabs[sender.tag]
        } else {
            selectedIndex = sender.tag
        }
        if activeNavigator.rootViewController.viewControllers.isEmpty {
            activeNavigator.start()
        }
        updateSelection()
    }

    private func reselectTab() {
        let navigator = activeNavigator
        let navigation = navigator.rootViewController
        if navigation.viewControllers.count > 1 {
            // clearAll() は一覧を再読込するため、履歴だけを戻す。
            let root = navigation.viewControllers.first as? VisitableViewController
            root?.appearReason = .revealedByPop
            navigation.popToRootViewController(animated: true)
            return
        }

        let webView = navigator.session.webView
        guard !webView.isLoading else { return }
        let scrollToStart = """
            (() => {
                const list = document.querySelector(".tanka-index");
                if (!list?.scrollLeft && !window.scrollY) return false;
                // vertical-rl の読み始めは右端（scrollLeft = 0）。
                const behavior = matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth";
                list?.scrollTo({ left: 0, behavior });
                window.scrollTo({ top: 0, behavior });
                return true;
            })()
            """
        webView.evaluateJavaScript(scrollToStart) { [weak self, weak navigator] scrolled, _ in
            guard scrolled as? Bool == false, let self, let navigator,
                  self.activeNavigator === navigator, self.presentedViewController == nil,
                  navigator.rootViewController.viewControllers.count == 1,
                  !navigator.session.webView.isLoading else { return }
            navigator.session.reload()
        }
    }

    private func updateSelection() {
        for (index, button) in tabButtons.enumerated() {
            // UIButtonの選択背景は付けず、色と読み上げで選択状態を伝える。
            let selected = index == selectedIndex
            button.tintColor = selected ? .utakataBlue : .utakataGray
            if selected {
                button.accessibilityTraits.insert(.selected)
            } else {
                button.accessibilityTraits.remove(.selected)
            }
        }
    }

    @objc private func composePost() {
        guard presentedViewController == nil else { return }
        activeNavigator.route(AppConfiguration.url(path: "tanka/new"))
    }

    @objc private func showMenu() {
        guard presentedViewController == nil else { return }
        let menu = MenuViewController { [weak self] url in
            self?.activeNavigator.route(url)
        }
        let sheet = UINavigationController(rootViewController: menu)
        sheet.modalPresentationStyle = .pageSheet
        sheet.sheetPresentationController?.detents = [.medium(), .large()]
        sheet.sheetPresentationController?.prefersGrabberVisible = true
        present(sheet, animated: true)
    }
}

extension BottomTabBarController: UINavigationControllerDelegate {
    func navigationController(
        _ navigationController: UINavigationController,
        willShow viewController: UIViewController,
        animated: Bool
    ) {
        let isRoot = viewController === navigationController.viewControllers.first
        let isFeed = isRoot && navigationController !== notificationNavigation
        let reading = !isRoot && (viewController as? VisitableViewController)?.readingTopSpace != nil
        navigationController.setNavigationBarHidden(isFeed || reading, animated: animated)
        if reading { viewController.installReadingBackButton() }
    }

    func navigationController(
        _ navigationController: UINavigationController,
        didShow viewController: UIViewController,
        animated: Bool
    ) {
        // 標準バーを隠した紙面でも、左端からの戻る操作を有効にする。
        guard let gesture = navigationController.interactivePopGestureRecognizer else { return }
        if gesture.delegate !== self {
            originalDelegates.setObject(gesture.delegate, forKey: gesture)
        }
        if navigationController.isNavigationBarHidden && navigationController.viewControllers.count > 1 {
            gesture.delegate = self
            gesture.isEnabled = true
        } else if gesture.delegate === self {
            gesture.delegate = originalDelegates.object(forKey: gesture)
        }
    }
}

extension BottomTabBarController: UIGestureRecognizerDelegate {
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        let navigation = activeNavigator.rootViewController
        return navigation.interactivePopGestureRecognizer === gestureRecognizer
            && navigation.viewControllers.count > 1 && navigation.transitionCoordinator == nil
    }
}

private extension VisitableViewController {
    // 本番HTMLの上余白内に収めて、一文字目をタップできるようにする。
    var readingTopSpace: CGFloat? {
        let path = initialVisitableURL.path
        if ["/timeline", "/tanka", "/tanka/popular", "/"].contains(path) { return 27 }
        if path == "/native/mypage" || path.range(of: "^/(kajin|tanka)/[0-9]+$", options: .regularExpression) != nil {
            return 24
        }
        return nil
    }
}

private final class ReadingBackButton: UIButton {}

private extension UIViewController {
    func installReadingBackButton() {
        guard let height = (self as? VisitableViewController)?.readingTopSpace,
              !view.subviews.contains(where: { $0 is ReadingBackButton }) else { return }

        let button = ReadingBackButton(type: .system)
        button.setImage(UIImage(named: "Lucide-chevron-left"), for: .normal)
        button.tintColor = .utakataGray
        button.accessibilityLabel = "戻る"
        button.addAction(UIAction { [weak self] _ in
            guard let navigation = self?.navigationController,
                  navigation.topViewController === self, navigation.transitionCoordinator == nil else { return }
            navigation.popViewController(animated: true)
        }, for: .touchUpInside)

        // 長い歌を縦に送っても矢印と本文が重ならないようにする。
        let paper = UIView()
        paper.backgroundColor = .white
        paper.isUserInteractionEnabled = false
        for element in [paper, button] {
            element.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(element)
        }
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            paper.topAnchor.constraint(equalTo: view.topAnchor),
            paper.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            paper.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            paper.bottomAnchor.constraint(equalTo: button.bottomAnchor),
            button.topAnchor.constraint(equalTo: safe.topAnchor),
            button.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            button.widthAnchor.constraint(equalToConstant: 56),
            button.heightAnchor.constraint(equalToConstant: height)
        ])
    }
}

private extension UIColor {
    static let utakataBlue = UIColor(red: 0, green: 149 / 255, blue: 217 / 255, alpha: 1)
    static let utakataGray = UIColor(red: 102 / 255, green: 107 / 255, blue: 112 / 255, alpha: 1)
}
