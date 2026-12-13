# 開発ガイドライン

## コマンドリスト

- Setup: `docker compose run --rm app bin/setup`
- Test: `docker compose run --rm app bin/test`
- Lint: `docker compose run --rm app bin/rubocop`

## 使用言語

ユーザーへの回答や、各種アウトプットに、日本語を使用する。

## iOSアプリの動作確認

- iPhone実機で本番環境に接続して確認することを基本とする。
- 未デプロイのRails側の変更や、テスト投稿・退会・通報など本番データを変更する検証にはローカル環境を使う。接続先の切り替え方は `ios/README.md` を参照する。

## Git運用

- `feature/` から始めるブランチ名とする
- 依存関係のある複数のPRは、`gh stack` を使ってStacked PRとして作成する

## GitHub PR作成

コードを変更する際は以下の方針でPRを作成する。

- Open状態で作成する
- タイトルは開発対象のIssueと同じとする
- PRの説明は、リポジトリのPRテンプレートと、そのコメントに従って記載する
- `Resolves` の記法を用いて開発対象のIssueと紐づける
- assigneeに実装者を指定する
