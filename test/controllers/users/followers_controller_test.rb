# frozen_string_literal: true

require 'test_helper'

describe Users::FollowersController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it 'フォロワーを表示する' do
      user = users(:hanako)
      users(:taro).follow(user)

      get users_user_followers_path(user)

      assert_response :success
      assert_includes response.body, users(:taro).name
      assert_not_includes response.body, users(:jiro).name
    end

    it '第三者のフォロワーからブロック中の相手を除き、解除後は再表示する' do
      viewer = users(:hanako)
      target = users(:jiro)
      users(:taro).follow(target)
      viewer.block_user!(users(:taro))
      sign_in viewer

      get users_user_followers_path(target)

      assert_not_includes response.body, users(:taro).name

      viewer.unblock_user!(users(:taro))
      get users_user_followers_path(target)

      assert_includes response.body, users(:taro).name
    end

    it 'ブロックした歌人のフォロワーを直接開くと404を返す' do
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get users_user_followers_path(users(:taro))

      assert_response :not_found
    end
  end
end
