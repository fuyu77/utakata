# frozen_string_literal: true

require 'test_helper'

describe FavoritesController do
  include Devise::Test::IntegrationHelpers

  before do
    @user = users(:hanako)
    @post = posts(:taro_first)
  end

  describe '#index' do
    it '「いいねした歌」に自分がいいねした短歌を表示する' do
      sign_in @user
      @user.follow(@post)

      get favorites_path

      assert_response :success
      assert_includes response.body, @post.tanka
    end

    it 'ブロックした歌人の短歌は解除するまで一覧に表示しない' do
      sign_in @user
      @user.follow(@post)
      @user.block_user!(users(:taro))
      get favorites_path

      assert_not_includes response.body, @post.tanka

      @user.unblock_user!(users(:taro))
      get favorites_path

      assert_includes response.body, @post.tanka
    end

    it '未ログインならログイン画面に移動する' do
      get favorites_path

      assert_redirected_to new_user_session_path
    end
  end
end
