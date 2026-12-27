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

    it 'ログインユーザーの投稿をCSVで出力する' do
      sign_in users(:hanako)

      get exports_path(format: :csv)

      assert_response :success
      assert_equal 'text/csv', response.media_type
      csv = CSV.parse(response.body.delete_prefix("\uFEFF"), headers: true)

      assert_equal [posts(:hanako_first).tanka, posts(:hanako_second).tanka].sort,
                   csv['短歌'].sort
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

    it '未ログインの場合はログイン画面へ遷移する' do
      get exports_path

      assert_redirected_to new_user_session_path
    end
  end
end
