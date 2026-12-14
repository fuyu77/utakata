# Utakata for iOS

## 起動方法

Xcodeで`Utakata.xcodeproj`を開き、`Utakata`スキームと実行先を選びます。接続先の既定値は次のとおりです。

| ビルド  | iPhone実機              | シミュレータ            |
| ------- | ----------------------- | ----------------------- |
| Debug   | `https://utakatanka.jp` | `http://localhost:3000` |
| Release | `https://utakatanka.jp` | `https://utakatanka.jp` |

実機ではホーム画面から起動した場合も本番環境に接続します。投稿やいいねは本番に反映されます。Debugのシミュレータでは、先にMacでRailsアプリを起動してください。

接続先を一時的に変えるには、Xcodeの個人用スキームで「Run → Arguments → Environment Variables」に`UTAKATA_ROOT_URL`を指定します。実機でMacのRailsに接続する場合は、`localhost`の代わりにiPhoneからアクセスできるMacのアドレスを使います。
