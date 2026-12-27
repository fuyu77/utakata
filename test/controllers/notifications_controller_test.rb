# frozen_string_literal: true

require 'test_helper'

describe NotificationsController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it 'フォローされた歌人に相手の名前とリンクを表示して既読にする' do
      follow = users(:taro).follow(users(:hanako))
      sign_in users(:hanako)

      get notifications_path

      assert_response :success
      assert_select '.vertical-flex div', text: '佐藤太郎さんにフォローされました' do
        assert_select 'a[href=?]', user_path(users(:taro)), text: '佐藤太郎'
      end
      assert_predicate follow.reload, :read?
    end

    it '作者にいいねした歌人と対象の短歌を表示し、他人宛ての通知は未読のまま残す' do
      target = posts(:hanako_first)
      like = users(:taro).follow(target)
      unrelated = users(:jiro).follow(users(:taro))
      sign_in users(:hanako)

      get notifications_path

      assert_select '.vertical-flex div', text: /佐藤太郎さんがいいねしました/ do
        assert_select 'a[href=?]', posts_post_followers_path(target), text: '春の歌です…'
      end
      assert_predicate like.reload, :read?
      assert_not unrelated.reload.read?
    end
  end
end
