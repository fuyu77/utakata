# frozen_string_literal: true

require 'test_helper'

describe Posts::FollowersController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '投稿をいいねしたユーザーを表示する' do
      post_record = posts(:hanako_first)
      users(:taro).follow(post_record)

      get posts_post_followers_path(post_record)

      assert_response :success
      assert_includes response.body, users(:taro).name
    end

    it '第三者の短歌にいいねした歌人からブロック中の相手を除き、解除後は再表示する' do
      viewer = users(:hanako)
      target = posts(:jiro_first)
      users(:taro).follow(target)
      viewer.block_user!(users(:taro))
      sign_in viewer

      get posts_post_followers_path(target)

      assert_not_includes response.body, users(:taro).name
      assert_select "#favorites_count_post_#{target.id}", text: '0'

      viewer.unblock_user!(users(:taro))
      get posts_post_followers_path(target)

      assert_includes response.body, users(:taro).name
    end

    it 'ブロックした歌人の短歌にいいねした人の一覧を直接開くと404を返す' do
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get posts_post_followers_path(posts(:taro_first))

      assert_response :not_found
    end
  end
end
