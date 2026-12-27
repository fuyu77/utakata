# frozen_string_literal: true

require 'test_helper'

describe Users::SearchController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '名前にキーワードを含む歌人だけを表示する' do
      sign_in users(:hanako)

      get users_search_index_path(keyword: '太郎')

      assert_response :success
      assert_includes response.body, users(:taro).name
      assert_not_includes response.body, users(:jiro).name
    end

    it '未ログインならログイン画面に移動する' do
      get users_search_index_path(keyword: '太郎')

      assert_redirected_to new_user_session_path
    end

    it 'ブロックした歌人も名前で検索できるが、短歌は表示しない' do
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get users_search_index_path(keyword: '太')

      assert_select 'a[href=?]', user_path(users(:taro)), text: users(:taro).name
      assert_not_includes response.body, posts(:taro_first).tanka
    end
  end
end
