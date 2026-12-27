# frozen_string_literal: true

require 'test_helper'

describe Users::FolloweesController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it 'その歌人がフォローしている歌人だけを表示する' do
      user = users(:hanako)
      user.follow(users(:taro))

      get users_user_followees_path(user)

      assert_response :success
      assert_includes response.body, users(:taro).name
      assert_not_includes response.body, users(:jiro).name
    end

    it '自分がブロックした歌人は他の歌人のフォロー一覧でも解除するまで表示しない' do
      viewer = users(:hanako)
      target = users(:jiro)
      target.follow(users(:taro))
      viewer.block_user!(users(:taro))
      sign_in viewer

      get users_user_followees_path(target)

      assert_not_includes response.body, users(:taro).name

      viewer.unblock_user!(users(:taro))
      get users_user_followees_path(target)

      assert_includes response.body, users(:taro).name
    end

    it 'ブロックした歌人のフォロー一覧を直接開くと404を返す' do
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get users_user_followees_path(users(:taro))

      assert_response :not_found
    end
  end
end
