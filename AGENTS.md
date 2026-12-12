# 開発ガイドライン

## コマンドリスト

- Setup: `docker compose run --rm app bin/setup`
- Test: `docker compose run --rm app bin/test`
- Lint: `docker compose run --rm app bin/rubocop`

## 使用言語

ユーザーへの回答や、各種アウトプットに、日本語を使用する。

## Git運用

- `feature/` から始めるブランチ名とする
- 依存関係のある複数のPRは、`gh stack` を使ってStacked PRとして作成する

## GitHub PR作成

GitHubのPR作成を指示された場合は、以下の方針でPRを作成する。

- Open状態で作成する
- タイトルは開発対象のIssueと同じとする
- PRの説明は、リポジトリのPRテンプレートと、そのコメントに従って記載する
- `Resolves` の記法を用いて開発対象のIssueと紐づける
- assigneeに実装者を指定する
