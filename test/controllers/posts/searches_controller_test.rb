# frozen_string_literal: true

require 'test_helper'

describe Posts::SearchesController do
  include Devise::Test::IntegrationHelpers

  describe '#show' do
    it '本文にキーワードを含む短歌だけを表示する' do
      sign_in users(:hanako)

      get posts_search_path(keyword: '秋')

      assert_response :success
      assert_includes response.body, posts(:taro_first).tanka
      assert_not_includes response.body, posts(:hanako_first).tanka
    end

    it 'キーワードが空なら歌人一覧に移動する' do
      sign_in users(:hanako)

      get posts_search_path(keyword: '')

      assert_redirected_to users_path
    end

    it 'キーワードに一致してもブロックした歌人の短歌を除く' do
      viewer = users(:hanako)
      viewer.block_user!(users(:taro))
      sign_in viewer

      get posts_search_path(keyword: '駅')

      assert_includes response.body, posts(:hanako_first).tanka
      assert_not_includes response.body, posts(:taro_first).tanka
    end

    it '未ログインならログイン画面に移動する' do
      get posts_search_path(keyword: '駅')

      assert_redirected_to new_user_session_path
    end
  end
end
