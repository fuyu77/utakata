# frozen_string_literal: true

require 'test_helper'

describe Posts::MySearchController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '一致する自分の投稿だけを返し、他人の一致する投稿と自分の不一致の投稿を除く' do
      posts(:taro_first).update!(tanka: '春の海です')
      sign_in users(:hanako)

      get posts_my_search_index_path(keyword: '春')

      assert_response :success
      assert_includes response.body, posts(:hanako_first).tanka
      assert_not_includes response.body, '春の海です'
      assert_not_includes response.body, posts(:hanako_second).tanka
    end

    it '未ログインならログイン画面に移動する' do
      get posts_my_search_index_path(keyword: '歌')

      assert_redirected_to new_user_session_path
    end
  end
end
