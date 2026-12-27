# frozen_string_literal: true

require 'test_helper'

describe Follow do
  describe '#follower' do
    it 'フォローした歌人といいねした歌人をそれぞれ取得できる' do
      user = users(:hanako)

      assert_equal user, user.follow(users(:taro)).reload.follower
      assert_equal users(:jiro), users(:jiro).follow(posts(:taro_first)).reload.follower
    end
  end

  describe '.notifications_for' do
    it '本人宛てのフォローといいねだけを返す' do
      user = users(:hanako)
      follow = users(:taro).follow(user)
      like = users(:jiro).follow(posts(:hanako_first))
      user.follow(users(:taro))

      assert_equal [follow, like], Follow.notifications_for(user).order(:id).to_a
    end

    it 'ブロックした歌人からの通知だけを除く' do
      user = users(:hanako)
      users(:taro).follow(user)
      users(:taro).follow(posts(:hanako_first))
      visible = users(:jiro).follow(user)
      user.block_user!(users(:taro))

      assert_equal [visible], Follow.notifications_for(user).to_a
    end
  end
end
