# frozen_string_literal: true

require 'test_helper'

describe RelationshipsController do
  include Devise::Test::IntegrationHelpers

  before do
    @user = users(:hanako)
    @followee = users(:taro)
  end

  describe '#create' do
    it 'フォローすると完了を知らせ、ボタンからフォローを解除できるようにする' do
      sign_in @user
      assert_difference 'Follow.count', 1 do
        post relationships_path, params: { user_id: @followee.id }, as: :turbo_stream
      end

      assert_response :success
      assert_select 'turbo-stream[action="replace"][target="toast"]'
      assert_select 'turbo-stream a[aria-pressed="true"][data-turbo-method="delete"]'
      assert @user.following?(@followee)
    end

    it '同じ歌人をもう一度フォローしてもフォロー数は増えない' do
      sign_in @user
      @user.follow(@followee)

      assert_no_difference 'Follow.count' do
        post relationships_path, params: { user_id: @followee.id }, as: :turbo_stream
      end

      assert_response :success
    end

    it '自分をブロックした歌人はフォローできる' do
      sign_in @user
      @followee.block_user!(@user)

      post relationships_path, params: { user_id: @followee.id }, as: :turbo_stream

      assert_response :success
      assert @user.following?(@followee)
    end

    it 'フォロー後に表示するフォロワー数に自分がブロックした歌人を含めない' do
      sign_in @user
      users(:jiro).follow(@followee)
      @user.block_user!(users(:jiro))

      post relationships_path, params: { user_id: @followee.id }, as: :turbo_stream

      assert_select "#followers_count_user_#{@followee.id}", text: '1'
    end

    it 'ブロックした歌人をフォローしようとすると404を返し、フォローしない' do
      sign_in @user
      @user.block_user!(users(:taro))

      assert_no_difference 'Follow.count' do
        post relationships_path, params: { user_id: @followee.id }, as: :turbo_stream
      end
      assert_response :not_found
    end

    it '未ログインならログイン画面に移動する' do
      post relationships_path, params: { user_id: @followee.id }

      assert_redirected_to new_user_session_path
    end
  end

  describe '#destroy' do
    it 'フォローを解除すると完了を知らせ、ボタンから再びフォローできるようにする' do
      sign_in @user
      @user.follow(@followee)

      assert_difference 'Follow.count', -1 do
        delete relationship_path(@followee), as: :turbo_stream
      end

      assert_response :success
      assert_select 'turbo-stream[action="replace"][target="toast"]'
      assert_select 'turbo-stream a[aria-pressed="false"][data-turbo-method="post"]'
      assert_not @user.following?(@followee)
    end

    it '自分をブロックした歌人のフォローを解除しても、相手のブロックは残る' do
      sign_in @user
      @user.follow(@followee)
      @followee.block_user!(@user)
      delete relationship_path(@followee), as: :turbo_stream

      assert_not @user.following?(@followee)
      assert @followee.blocks.exists?(blocked_user: @user)
    end

    it 'ブロックした歌人のフォローを解除しようとすると404を返し、フォローを残す' do
      sign_in @user
      @user.follow(@followee)
      @user.block_user!(users(:taro))

      assert_no_difference 'Follow.count' do
        delete relationship_path(@followee), as: :turbo_stream
      end
      assert_response :not_found
    end

    it '未ログインならログイン画面に移動する' do
      delete relationship_path(@followee)

      assert_redirected_to new_user_session_path
    end
  end
end
