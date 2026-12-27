# frozen_string_literal: true

require 'test_helper'

describe ExportsController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it 'HTMLではCSVのダウンロード先を表示する' do
      sign_in users(:hanako)

      get exports_path

      assert_select 'a[href=?]', exports_path(format: :csv)
    end

    it '自分の短歌だけを投稿日時の新しい順にCSVに出力する' do
      sign_in users(:hanako)

      get exports_path(format: :csv)

      assert_response :success
      assert_equal 'text/csv', response.media_type
      csv = CSV.parse(response.body.delete_prefix("\uFEFF"), headers: true)

      assert_equal [posts(:hanako_second).tanka, posts(:hanako_first).tanka], csv['短歌']
    end

    it 'CSVのいいね数からブロックした歌人の分だけを除く' do
      target = posts(:hanako_first)
      users(:taro).follow(target)
      users(:jiro).follow(target)
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get exports_path(format: :csv)

      rows = CSV.parse(response.body.delete_prefix("\uFEFF"), headers: true)

      assert_equal '1', rows.find { |row| row['短歌'] == target.tanka }['いいね数']
    end

    it '未ログインならログイン画面に移動する' do
      get exports_path

      assert_redirected_to new_user_session_path
    end
  end
end
