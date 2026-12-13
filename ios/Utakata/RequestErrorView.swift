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

    private var message: (icon: String, title: String) {
        switch error {
        case .web:
            return ("Lucide-wifi-off", "ページを読み込めませんでした")
        case .http(.client(.notFound)):
            return ("Lucide-file-question-mark", "ページが見つかりませんでした")
        case .http(.server):
            return ("Lucide-circle-alert", "サーバーで問題が発生しました")
        case .http(.client), .load:
            return ("Lucide-circle-alert", "ページを表示できませんでした")
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(message.icon)
                .resizable()
                .frame(width: 36, height: 36)
                .foregroundStyle(Color(white: 0.66))
                .accessibilityHidden(true)
                .padding(.bottom, 4)
            Text(message.title)
                .font(.headline)
            if case .web = error {
                Text("通信環境を確認してください。")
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
