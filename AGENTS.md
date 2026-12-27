# 開発ガイドライン

## コマンドリスト

- Setup: `docker compose run --rm app bin/setup`
- Test: `docker compose run --rm app bin/test`
- Lint: `docker compose run --rm app bin/rubocop`
- JavaScript Test: `npm test`
- JavaScript Lint: `npm run lint`

## テスト方針

- 実装ファイルとテストファイルを1対1で対応させる。Concernも定義元に対応させ、機能横断のテストファイルは作らない。
- `describe` は公開メソッドごと（Rubyは `#name`・`.name`）、バリデーションは属性ごとに分ける。`it` に条件と結果を書く。
- 基本動作・境界・例外を単体で検証し、結合テストでは処理の連携を確かめる。
- 静的な文言・見た目・内部手順・ライブラリ自体の挙動は固定しない。
- カバー率より、テストを読めば主要な仕様が分かることを優先する。

## 使用言語

ユーザーへの回答や、各種アウトプットに、日本語を使用する。

## GitHub PR作成

コードを変更する際は以下の方針でPRを作成する。

- Open状態で作成する
- PRの説明は、リポジトリのPRテンプレートと、そのコメントに従って記載する
- 開発対象のIssueが存在する場合は、 `Resolves` の記法を用いて開発対象のIssueと紐づける
- assigneeに実装者を指定する
- 依存関係のある複数のPRは、`gh stack` を使ってStacked PRとして作成する
