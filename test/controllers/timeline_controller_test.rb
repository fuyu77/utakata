# frozen_string_literal: true

require 'test_helper'

describe TimelineController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '「フォロー中」には自分とフォローしている歌人の短歌だけを表示する' do
      user = users(:hanako)
      user.follow(users(:taro))
      sign_in user

      get timeline_index_path

      assert_includes response.body, posts(:hanako_first).tanka
      assert_includes response.body, posts(:taro_first).tanka
      assert_not_includes response.body, posts(:jiro_first).tanka
    end

    it 'フォローしていてもブロックした歌人の短歌は表示しない' do
      viewer = users(:hanako)
      viewer.follow(users(:taro))
      viewer.block_user!(users(:taro))
      sign_in viewer

      get timeline_index_path

      assert_includes response.body, posts(:hanako_first).tanka
      assert_not_includes response.body, posts(:taro_first).tanka
    end

    it '未ログインならログイン画面に移動する' do
      get timeline_index_path

      assert_redirected_to new_user_session_path
    end
  end
end
