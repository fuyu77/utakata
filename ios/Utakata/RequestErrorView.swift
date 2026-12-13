import HotwireNative
import SwiftUI

extension UIViewController {
    func showRequestError(_ error: HotwireNativeError, retryHandler: (() -> Void)?) {
        removeRequestError()
        let retry = retryHandler.map { handler in
            { [weak self] in
                self?.removeRequestError()
                handler()
            }
        }
        let host = UIHostingController(rootView: RequestErrorView(error: error, retry: retry))
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }

    private func removeRequestError() {
        guard let host = children.first(where: { $0 is UIHostingController<RequestErrorView> }) else { return }
        host.willMove(toParent: nil)
        host.view.removeFromSuperview()
        host.removeFromParent()
    }
}

struct RequestErrorView: View {
    let error: HotwireNativeError
    let retry: (() -> Void)?

    private var message: (title: String, detail: String?) {
        switch error {
        case .web:
            return ("ページを読み込めませんでした", "通信環境を確認してください。")
        case .http(.client(.notFound)):
            return ("ページが見つかりませんでした", "削除されたか、公開が終了した可能性があります。")
        case .http(.client):
            return ("ページを表示できませんでした", "このページにはアクセスできません。")
        case .http(.server):
            return ("ページを読み込めませんでした", "サーバーで問題が発生しています。")
        case .load:
            return ("ページを表示できませんでした", nil)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(message.title)
                .font(.headline)
            if let detail = message.detail {
                Text(detail)
                    .foregroundStyle(.secondary)
            }
            if let retry {
                Button(action: retry) {
                    Text("再試行")
                        .frame(minWidth: 88, minHeight: 44)
                        .contentShape(Rectangle())
                }
            }
        }
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.ignoresSafeArea())
        .environment(\.colorScheme, .light)
    }
}
