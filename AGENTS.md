# 開発ガイドライン

## コマンドリスト

- Set up: `docker compose run --rm app bin/setup`
- Rails Test: `docker compose run --rm app bin/test`
- Rails Lint: `docker compose run --rm app bin/rubocop`
- JavaScript Test: `docker compose run --rm app npm test`
- JavaScript Lint: `docker compose run --rm app npm run lint`

## 使用言語

ユーザーへの回答や、各種アウトプットに、日本語を使用する。

## テスト方針

- 仕様の網羅的なカバーよりも、テストケースを読んで主要な仕様をわかりやすく理解できることを重視する
- 実装ファイルとテストファイルを1対1で対応させる。Concernなどの共通機能についてもそうする
- `describe` は公開メソッドごと、バリデーションの場合は属性ごとに分ける。`it` に条件と結果を書く
- 基本動作・境界・例外を単体で検証し、結合テストでは処理の連携を確かめる
- アプリケーションの仕様に含まれない文言・見た目・実装の詳細や、ライブラリ自体の挙動は検証対象としない

## GitHub PR作成

コードを変更する際は以下の方針でPRを作成する。

- Open状態で作成する
- PRの説明は、リポジトリのPRテンプレートと、そのコメントに従って記載する
- 開発対象のIssueが存在する場合は、 `Resolves` の記法を用いて開発対象のIssueと紐づける
- assigneeに実装者を指定する
- 依存関係のある複数のPRは、`gh stack` を使ってStacked PRとして作成する
