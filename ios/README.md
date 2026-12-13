# Utakata for iOS

Hotwire Nativeを利用した検証用iOSアプリです。画面の内容はRailsアプリが配信し、iOS側が画面遷移を管理します。

## 起動方法

Xcodeで`Utakata.xcodeproj`を開き、`Utakata`スキームと実行先を選びます。接続先の既定値は次のとおりです。

| ビルド  | iPhone実機              | シミュレータ            |
| ------- | ----------------------- | ----------------------- |
| Debug   | `https://utakatanka.jp` | `http://localhost:3000` |
| Release | `https://utakatanka.jp` | `https://utakatanka.jp` |

実機ではホーム画面から起動した場合も本番環境に接続します。投稿やいいねは本番に反映されます。Debugのシミュレータでは、先にMacでRailsアプリを起動してください。

接続先を一時的に変えるには、Xcodeの個人用スキームで「Run → Arguments → Environment Variables」に`UTAKATA_ROOT_URL`を指定します。実機でMacのRailsに接続する場合は、`localhost`の代わりにiPhoneからアクセスできるMacのアドレスを使います。

## 画面遷移

画面遷移ルールは`public/configurations/ios_v1.json`で一元管理しています。同じファイルをアプリの初期設定として同梱し、起動後にRailsが配信する`/configurations/ios_v1.json`で更新します。

起動時に認証状態を確認し、未ログインの場合はログイン画面を表示します。認証後は短歌、検索、通知、マイページの4つのタブへ切り替わります。各タブは独立したNavigation Stackを持ちますが、ログアウト時にはすべて破棄されます。

短歌タブの直下には「人気」「新着」「フォロー中」のフィードタブを表示します。フィード間の移動には既存のRails側のURLを使用し、短歌詳細などフィード以外の画面ではフィードタブを非表示にします。
