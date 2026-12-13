# Utakata for iOS

Xcodeで`ios/Utakata.xcodeproj`を開き、`Utakata`スキームを選びます。

## iPhone実機での初回起動

**実機では本番環境に接続します。投稿やいいねは本番に反映されます。**

1. Xcodeの「Settings → Apple Accounts」でApple Accountにサインインします。自分のiPhoneでの検証には無料のPersonal Teamを使えます。
2. iPhoneをUSBでMacに接続し、ロックを解除します。Xcodeの実行先にiPhoneを選び、信頼の確認が出たら許可します。
3. iPhoneの「設定 → プライバシーとセキュリティ → デベロッパモード」をオンにします。再起動後に有効化を確認します。
4. Xcodeでプロジェクトを選び、「TARGETS → Utakata → Signing & Capabilities」で「Debug」を選びます。「Automatically manage signing」を有効にし、「Team」に自分のPersonal Teamを指定します。個人のTeam IDはコミットしないでください。
5. iPhoneのロックを解除した状態でXcodeのRun（⌘R）を実行します。開発元が未信頼と表示されたら、iPhoneの「設定 → 一般 → VPNとデバイス管理」で自分の開発元を信頼して再度開きます。
6. 未ログインならログインし、短歌一覧から一首の詳細を開けることを確認します。

### 署名期限が切れたら

Personal Teamの[プロビジョニングプロファイルは発行から7日間有効](https://developer.apple.com/help/account/basics/about-your-developer-account/)です。入力中の短歌は事前に控えてください。

1. iPhoneをMacに接続してロックを解除し、Xcodeで実行先とTeamが前回と同じことを確認します。
2. Run（⌘R）で再ビルドし、既存のアプリに上書きインストールします。先にアプリを削除する必要はありません。

## シミュレータでの起動

[開発環境構築手順](../README.md#開発環境構築手順)に従ってMacでRailsを起動し、XcodeでiPhoneシミュレータを選んでRun（⌘R）を実行します。

## 接続先の変更

| ビルド  | iPhone実機              | シミュレータ            |
| ------- | ----------------------- | ----------------------- |
| Debug   | `https://utakatanka.jp` | `http://localhost:3000` |
| Release | `https://utakatanka.jp` | `https://utakatanka.jp` |

接続先を一時的に変えるには、Xcodeの個人用スキームで「Run → Arguments → Environment Variables」に`UTAKATA_ROOT_URL`を指定してRunを実行します。実機でアプリを終了してホーム画面から起動し直すと、本番環境に接続します。

## 起動できないとき

- **ビルドやインストールに失敗する場合**は、Xcodeの「Signing & Capabilities」でTeamと署名エラーを確認します。実機が選べない場合は接続とデベロッパモードを確認します。
- **アプリが開いても画面を読み込めない場合**は、接続先を同じ端末のSafariで開いて確認します。実機の`localhost`はiPhone自身を指すため、MacのRailsにはiPhoneからアクセスできるMacのアドレスを指定します。
