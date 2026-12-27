# frozen_string_literal: true

require 'test_helper'

describe Posts::MySearchController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '「自分の短歌」では本文にキーワードを含む短歌だけを表示する' do
      sign_in users(:hanako)

      get posts_my_search_index_path(keyword: '駅')

      assert_response :success
      assert_includes response.body, posts(:hanako_first).tanka
      assert_not_includes response.body, posts(:hanako_second).tanka
    end

    it '「自分の短歌」では同じキーワードを含む他の歌人の短歌を表示しない' do
      sign_in users(:hanako)

      get posts_my_search_index_path(keyword: '駅')

      assert_includes response.body, posts(:hanako_first).tanka
      assert_not_includes response.body, posts(:taro_first).tanka
    end

    it '未ログインならログイン画面に移動する' do
      get posts_my_search_index_path(keyword: '駅')

      assert_redirected_to new_user_session_path
    end
  end
end
