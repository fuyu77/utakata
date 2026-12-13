import UIKit

final class MenuViewController: UITableViewController {
    private let items: [(title: String, symbol: String, path: String)] = [
        ("マイページ", "person", "native/mypage"),
        ("フォロー中", "person.2", "timeline"),
        ("いいねした歌", "heart", "favorites"),
        ("検索", "magnifyingglass", "tanka/search"),
        ("設定", "gearshape", "users/edit")
    ]
    private let onSelect: (URL) -> Void

    init(onSelect: @escaping (URL) -> Void) {
        self.onSelect = onSelect
        super.init(style: .plain)
        title = "メニュー"
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "閉じる", style: .plain, target: self, action: #selector(close)
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "item")
        tableView.separatorStyle = .none
        tableView.cellLayoutMarginsFollowReadableWidth = true
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "item", for: indexPath)
        let item = items[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = item.title
        content.image = UIImage(systemName: item.symbol)
        content.imageProperties.tintColor = .label
        content.imageProperties.reservedLayoutSize = CGSize(width: 24, height: 24)
        content.directionalLayoutMargins.top = 14
        content.directionalLayoutMargins.bottom = 14
        cell.contentConfiguration = content
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let url = AppConfiguration.url(path: items[indexPath.row].path)
        dismiss(animated: true) { [onSelect] in onSelect(url) }
    }

    @objc private func close() {
        dismiss(animated: true)
    }
}
