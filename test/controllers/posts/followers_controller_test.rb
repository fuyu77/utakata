# frozen_string_literal: true

require 'test_helper'

describe Posts::FollowersController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '短歌にいいねした歌人を表示する' do
      post_record = posts(:hanako_first)
      users(:taro).follow(post_record)

      get posts_post_followers_path(post_record)

      assert_response :success
      assert_includes response.body, users(:taro).name
    end

    it 'ブロックした歌人は「いいねした人」に表示せず、解除すると再び表示する' do
      viewer = users(:hanako)
      target = posts(:jiro_first)
      users(:taro).follow(target)
      viewer.block_user!(users(:taro))
      sign_in viewer

      get posts_post_followers_path(target)

      assert_not_includes response.body, users(:taro).name

      viewer.unblock_user!(users(:taro))
      get posts_post_followers_path(target)

      assert_includes response.body, users(:taro).name
    end

    it '「いいねした人」に表示するいいね数からブロックした歌人の分を除く' do
      target = posts(:jiro_first)
      users(:taro).follow(target)
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get posts_post_followers_path(target)

      assert_select "#favorites_count_post_#{target.id}", text: '0'
    end

    it 'ブロックした歌人の短歌にいいねした人の一覧を直接開くと404を返す' do
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get posts_post_followers_path(posts(:taro_first))

      assert_response :not_found
    end
  end
end
