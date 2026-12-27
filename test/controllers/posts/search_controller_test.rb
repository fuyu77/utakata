# frozen_string_literal: true

require 'test_helper'

describe Posts::SearchController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '投稿をキーワードで検索する' do
      sign_in users(:hanako)

      get posts_search_index_path(keyword: '秋')

      assert_response :success
      assert_includes response.body, posts(:taro_first).tanka
      assert_not_includes response.body, posts(:hanako_first).tanka
    end

    it 'キーワードが空の場合はユーザー一覧へ遷移する' do
      sign_in users(:hanako)

      get posts_search_index_path(keyword: '')

      assert_redirected_to users_path
    end

    it 'キーワードに一致してもブロックした作者の短歌を除く' do
      viewer = users(:hanako)
      viewer.block_user!(users(:taro))
      sign_in viewer

      get posts_search_index_path(keyword: '歌')

      assert_includes response.body, posts(:hanako_first).tanka
      assert_not_includes response.body, posts(:taro_first).tanka
    end

    it '未ログインならログイン画面に移動する' do
      get posts_search_index_path(keyword: '歌')

      assert_redirected_to new_user_session_path
    end
  end
end
