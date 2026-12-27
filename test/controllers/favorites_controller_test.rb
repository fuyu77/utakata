# frozen_string_literal: true

require 'test_helper'

describe FavoritesController do
  include Devise::Test::IntegrationHelpers

  before do
    @user = users(:hanako)
    @post = posts(:taro_first)
  end

  describe '#index' do
    it 'いいねした投稿を表示する' do
      sign_in @user
      @user.follow(@post)

      get favorites_path

      assert_response :success
      assert_includes response.body, @post.tanka
    end

    it 'ブロックした作者の短歌は解除するまで一覧に表示しない' do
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

  describe '#create' do
    it 'いいねして更新後の件数を返す' do
      sign_in @user
      assert_difference 'Follow.count', 1 do
        post favorites_path, params: { post_id: @post.id }, as: :turbo_stream
      end

      assert_response :success
      assert @user.following?(@post)
      assert_select 'turbo-stream[action="update"][target=?]',
                    "favorites_count_post_#{@post.id}", text: '1'
    end

    it 'いいね済みの投稿には重複していいねしない' do
      sign_in @user
      @user.follow(@post)

      assert_no_difference 'Follow.count' do
        post favorites_path, params: { post_id: @post.id }, as: :turbo_stream
      end

      assert_response :success
    end

    it 'ブロックした歌人のいいねを除いた件数を返す' do
      sign_in @user
      users(:jiro).follow(@post)
      @user.block_user!(users(:jiro))

      post favorites_path, params: { post_id: @post.id }, as: :turbo_stream

      assert_select "#favorites_count_post_#{@post.id}", text: '1'
    end

    it 'ブロック中の相手へのいいねは404を返し、記録を変えない' do
      sign_in @user
      @user.block_user!(users(:taro))

      assert_no_difference 'Follow.count' do
        post favorites_path, params: { post_id: @post.id }, as: :turbo_stream
      end
      assert_response :not_found
    end

    it 'ブロックされた側からはいいねできる' do
      sign_in @user
      users(:taro).block_user!(@user)

      post favorites_path, params: { post_id: @post.id }, as: :turbo_stream

      assert @user.following?(@post)
    end

    it '未ログインならいいねを追加せずログイン画面に移動する' do
      assert_no_difference 'Follow.count' do
        post favorites_path, params: { post_id: @post.id }, as: :turbo_stream
      end

      assert_redirected_to new_user_session_path
    end
  end

  describe '#destroy' do
    it 'いいねを外して更新後の件数を返す' do
      sign_in @user
      @user.follow(@post)

      assert_difference 'Follow.count', -1 do
        delete favorite_path(@post), as: :turbo_stream
      end

      assert_response :success
      assert_not @user.following?(@post)
      assert_select 'turbo-stream[action="update"][target=?]',
                    "favorites_count_post_#{@post.id}", text: '0'
    end

    it 'ブロック中の相手へのいいね解除は404を返し、記録を変えない' do
      sign_in @user
      @user.follow(@post)
      @user.block_user!(users(:taro))

      assert_no_difference 'Follow.count' do
        delete favorite_path(@post), as: :turbo_stream
      end
      assert_response :not_found
    end

    it '未ログインならいいねを解除せずログイン画面に移動する' do
      @user.follow(@post)

      delete favorite_path(@post), as: :turbo_stream

      assert_redirected_to new_user_session_path
      assert @user.following?(@post)
    end
  end
end
