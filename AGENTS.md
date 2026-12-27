# 開発ガイドライン

## コマンドリスト

- Setup: `docker compose run --rm app bin/setup`
- Test: `docker compose run --rm app bin/test`
- Lint: `docker compose run --rm app bin/rubocop`
- JavaScript Test: `npm test`
- JavaScript Lint: `npm run lint`

## テストの書き方

機能を変更する前に、対象のテストの見出しとケース名を上から読み、変える仕様と維持する仕様を確認する。

### 仕様を置く場所

- Ruby のユニットテストは対象のパスに対応する `test/models/*_test.rb`、`test/helpers/*_test.rb`、`test/lib/*_test.rb` などに置く。Concern が提供する操作を特定のモデルの公開 API として使う場合は、そのモデルにまとめる。例として、フォローといいねは `test/models/user_test.rb` の `#follow`、通知の抽出は `test/models/follow_test.rb` の `.notifications_for` に置く。
- リクエストから表示・保存までを通す結合テストは `test/controllers/*_controller_test.rb` に置く。通知先と未読の初期値は `User#follow` で検証し、受信者の画面に相手の名前と短歌へのリンクが表示され、既読になることは `NotificationsController#index` で検証する。
- 複数画面にまたがる操作は、テーマが分かるファイルと見出しでまとめる。例として、ブロック中と解除後の一覧・通知の変化は `test/controllers/blocked_users_visibility_test.rb` に置く。歌人ページ単独のボタン表示は `UsersController#show` に置く。
- JavaScript は `app/assets/javascripts` 以下と同じ構成で `test/javascript/**/*.test.js` に置く。Stimulus はコントローラー名、次にメソッド名で `describe` を分ける。イベント起点の処理は `turbo:load` のようにイベント名を明示する。例として、端末ごとの共有可否は `shouldUseNativeShare`、共有の失敗と中止で保存の有無が変わることは `download` で検証する。

### ケースの組み立てとレビュー

- Ruby は `describe User` の下に `describe '#follow'`、クラスメソッドなら `describe '.refresh!'` と書く。バリデーションは `describe 'twitter_idのバリデーション'` のように属性でまとめる。
- `it` は条件と結果が分かる日本語で、基本動作、境界、例外の順に並べる。例として `it '短歌にいいねすると作者宛ての未読通知を保存する'` では作者の ID と未読状態の両方を確認する。独立して変わる仕様はケースを分ける。
- 共通の準備は最小限にし、結果を左右する値はケース内に書く。境界は15文字と16文字のように両側を比べる。期待値に本体の集計処理を使わず、用意したデータから具体的な件数や対象を示す。
- レビューでは、どんな誤りを検知できるかを確認する。代表例は条件を一時的に変えて意図した理由で失敗することを確かめ、元に戻して全体を実行する。削除・統合したケースの保証先や、保証を外す理由を PR に残す。

## 使用言語

ユーザーへの回答や、各種アウトプットに、日本語を使用する。

## GitHub PR作成

コードを変更する際は以下の方針でPRを作成する。

- Open状態で作成する
- PRの説明は、リポジトリのPRテンプレートと、そのコメントに従って記載する
- 開発対象のIssueが存在する場合は、 `Resolves` の記法を用いて開発対象のIssueと紐づける
- assigneeに実装者を指定する
- 依存関係のある複数のPRは、`gh stack` を使ってStacked PRとして作成する
