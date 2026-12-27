# frozen_string_literal: true

require 'test_helper'

describe RelationshipsController do
  include Devise::Test::IntegrationHelpers

  before do
    @user = users(:hanako)
    @followee = users(:taro)
    sign_in @user
  end

  describe '#create' do
    it 'フォロー後にトーストと解除用ボタンを返す' do
      assert_difference 'Follow.count', 1 do
        post relationships_path, params: { user_id: @followee.id }, as: :turbo_stream
      end

      assert_response :success
      assert_select 'turbo-stream[action="replace"][target="toast"]'
      assert_select 'turbo-stream[method="morph"] a.poet-follow[aria-pressed="true"][data-turbo-method="delete"]'
      assert_select '.poet-follow[data-turbo-confirm]', count: 0
      assert @user.following?(@followee)
    end

    it 'フォロー済みのユーザーを重複してフォローしない' do
      @user.follow(@followee)

      assert_no_difference 'Follow.count' do
        post relationships_path, params: { user_id: @followee.id }, as: :turbo_stream
      end

      assert_response :success
    end

    it 'ブロックされた側からもフォローでき、相手には通知を表示しない' do
      @followee.block_user!(@user)
      get user_path(@followee)

      assert_select 'a.poet-follow[href=?][aria-pressed="false"][data-turbo-method="post"]',
                    relationships_path(user_id: @followee.id)
      post relationships_path, params: { user_id: @followee.id }, as: :turbo_stream

      assert @user.following?(@followee)
      sign_in @followee
      get notifications_path

      assert_not_includes response.body, @user.name
    end
  end

  describe '#destroy' do
    it '解除後にトーストと再フォロー用ボタンを返す' do
      @user.follow(@followee)

      assert_difference 'Follow.count', -1 do
        delete relationship_path(@followee), as: :turbo_stream
      end

      assert_response :success
      assert_select 'turbo-stream[action="replace"][target="toast"]'
      assert_select 'turbo-stream[method="morph"] a.poet-follow[aria-pressed="false"][data-turbo-method="post"]'
      assert_not @user.following?(@followee)
    end

    it 'ブロックされた側がフォローを外してもブロックは残る' do
      @user.follow(@followee)
      @followee.block_user!(@user)
      delete relationship_path(@followee), as: :turbo_stream

      assert_not @user.following?(@followee)
      assert @followee.blocks.exists?(blocked_user: @user)
    end
  end
end
