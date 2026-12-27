# 短歌投稿サイト Utakata

## 概要

短歌を投稿・共有できるサイトです。[アカウント登録](https://utakatanka.jp/users/sign_up)して使ってみてください。

## 開発環境構築手順

```sh
docker compose build
docker compose run --rm app bin/setup
docker compose up
```

### アプリケーション

<http://localhost:3000>

### メール

<http://localhost:3000/letter_opener>

## アセットのビルド

開発時は `docker compose up` で [Procfile.dev](Procfile.dev) の `npm run build:watch` が起動し、Webpack が JavaScript と CSS を `app/assets/builds` に出力します。

手動でプリコンパイルする場合は、Ruby の依存関係をインストールし、[本番設定](config/environments/production.rb)で必要なマスターキー（`RAILS_MASTER_KEY` または `config/master.key`）と [PostgreSQL の接続先](config/database.yml)（`DATABASE_URL`）を設定します。`assets:precompile` は Webpack を実行しないため、先に `npm run build` で最新の JavaScript と CSS を生成してください。

```sh
npm ci
npm run build
RAILS_ENV=production SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile
```

Heroku では Node.js buildpack が `npm run build` を実行した後、Ruby buildpack が Propshaft で配信用ファイルを生成します。

## 技術スタック

- Heroku-26
- PostgreSQL 17
- Node.js 26
- Ruby 4
- Rails 8
- Hotwire
  - Turbo
  - Stimulus
- Bootstrap 5
- Webpack 5
