# 開発ガイドライン

## 開発用コマンド

| 用途                 | コマンド                                   |
| -------------------- | ------------------------------------------ |
| 環境構築             | `docker compose run --rm app bin/setup`    |
| Railsのテスト        | `docker compose run --rm app bin/test`     |
| Railsの静的解析      | `docker compose run --rm app bin/rubocop`  |
| JavaScriptのテスト   | `docker compose run --rm app npm test`     |
| JavaScriptの静的解析 | `docker compose run --rm app npm run lint` |

## テスト方針

- テストケースを読んで主要な仕様をわかりやすく理解できることを第一の目的とする。仕様の網羅的な検証は要求しない
- 実装ファイルとテストファイルを1対1で対応させる
- `describe` は公開メソッドごとに分ける。バリデーションの場合は属性ごとに分ける
- `it` には、条件と期待する結果を明示する。アプリケーション内の用語で説明する
- 単体テストでは個々の処理の振る舞いを、結合テストでは処理間の連携を検証する
- 静的な文言・見た目や、実装の詳細・ライブラリ自体の挙動は検証しない
- テストデータは実際の利用を想定したものにする

## 使用言語

ユーザーへの回答や、各種アウトプットに、日本語を使用する。

## GitHub PR作成

コードを変更する際は以下の方針でPRを作成する。

- Open状態で作成する
- PRの説明は、リポジトリのPRテンプレートと、そのコメントに従って記載する
- 開発対象のIssueが存在する場合は、 `Resolves` の記法を用いて開発対象のIssueと紐づける
- assigneeにユーザーを指定する
- 依存関係のある複数のPRは、`gh stack` を使ってStacked PRとして作成する

## GitHub Issue作成

ユーザーからIssue作成を指示された際は以下の方針で作成する。

- Backlogステータスで作成する
- assigneeにユーザーを指定する
