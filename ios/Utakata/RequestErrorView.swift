import HotwireNative
import SwiftUI

struct RequestErrorView: ErrorPresentableView {
    let error: HotwireNativeError
    let handler: ErrorPresenter.Handler?

    var body: some View {
        VStack(spacing: 12) {
            Text("ページを読み込めませんでした")
                .font(.headline)
            if case .web = error {
                Text("通信環境を確認してください。")
                    .foregroundStyle(.secondary)
            } else if let status = error.statusCode {
                Text("エラーコード \(String(status))")
                    .foregroundStyle(.secondary)
            }
            if let handler {
                Button(action: handler) {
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
