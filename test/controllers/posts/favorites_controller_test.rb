# frozen_string_literal: true

require 'test_helper'

describe Posts::FavoritesController do
  include Devise::Test::IntegrationHelpers

  before do
    @user = users(:hanako)
    @post = posts(:taro_first)
  end

  describe '#create' do
    it '短歌にいいねすると、いいね数が1件増える' do
      sign_in @user
      assert_difference 'Follow.count', 1 do
        post post_favorite_path(@post), as: :turbo_stream
      end

      assert_response :success
      assert @user.following?(@post)
      assert_select 'turbo-stream[action="update"][target=?]',
                    "favorites_count_post_#{@post.id}", text: '1'
    end

    it '同じ短歌にもう一度いいねしても、いいね数は増えない' do
      sign_in @user
      @user.follow(@post)

      assert_no_difference 'Follow.count' do
        post post_favorite_path(@post), as: :turbo_stream
      end

      assert_response :success
    end

    it 'いいねを追加した後も、ブロックした歌人の分はいいね数に含めない' do
      sign_in @user
      users(:jiro).follow(@post)
      @user.block_user!(users(:jiro))

      post post_favorite_path(@post), as: :turbo_stream

      assert_select "#favorites_count_post_#{@post.id}", text: '1'
    end

    it 'ブロックした歌人の短歌にいいねしようとすると404を返し、いいねを追加しない' do
      sign_in @user
      @user.block_user!(users(:taro))

      assert_no_difference 'Follow.count' do
        post post_favorite_path(@post), as: :turbo_stream
      end
      assert_response :not_found
    end

    it '自分をブロックした歌人の短歌にはいいねできる' do
      sign_in @user
      users(:taro).block_user!(@user)

      post post_favorite_path(@post), as: :turbo_stream

      assert @user.following?(@post)
    end

    it '未ログインならいいねを追加せずログイン画面に移動する' do
      assert_no_difference 'Follow.count' do
        post post_favorite_path(@post), as: :turbo_stream
      end

      assert_redirected_to new_user_session_path
    end
  end

  describe '#destroy' do
    it 'いいねを取り消すと、いいね数が1件減る' do
      sign_in @user
      @user.follow(@post)

      assert_difference 'Follow.count', -1 do
        delete post_favorite_path(@post), as: :turbo_stream
      end

      assert_response :success
      assert_not @user.following?(@post)
      assert_select 'turbo-stream[action="update"][target=?]',
                    "favorites_count_post_#{@post.id}", text: '0'
    end

    it 'ブロックした歌人の短歌へのいいねを取り消そうとすると404を返し、いいねを残す' do
      sign_in @user
      @user.follow(@post)
      @user.block_user!(users(:taro))

      assert_no_difference 'Follow.count' do
        delete post_favorite_path(@post), as: :turbo_stream
      end
      assert_response :not_found
    end

    it '未ログインならいいねを取り消さずログイン画面に移動する' do
      @user.follow(@post)

      delete post_favorite_path(@post), as: :turbo_stream

      assert_redirected_to new_user_session_path
      assert @user.following?(@post)
    end
  end
end
