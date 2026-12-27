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
      assert_select 'a[href=?]', user_path(users(:taro)), text: users(:taro).name
      assert_predicate follow.reload, :read?
    end

    it '作者にいいねした歌人と対象の短歌を表示して既読にする' do
      target = posts(:hanako_first)
      like = users(:taro).follow(target)
      sign_in users(:hanako)

      get notifications_path

      assert_select 'a[href=?]', user_path(users(:taro)), text: users(:taro).name
      assert_select 'a[href=?]', posts_post_followers_path(target), text: /春の歌です/
      assert_predicate like.reload, :read?
    end

    it '他人宛ての通知を表示せず未読のまま残す' do
      unrelated = users(:jiro).follow(users(:taro))
      sign_in users(:hanako)

      get notifications_path

      assert_not_includes response.body, users(:jiro).name
      assert_not unrelated.reload.read?
    end

    it '未ログインならログイン画面に移動する' do
      get notifications_path

      assert_redirected_to new_user_session_path
    end

    it 'ブロック中の相手からのいいねは非表示かつ未読のまま残し、他の通知だけを既読にする' do
      user = users(:hanako)
      hidden = users(:taro).follow(posts(:hanako_first))
      visible = users(:jiro).follow(user)
      user.block_user!(users(:taro))
      sign_in user

      get notifications_path

      assert_not_includes response.body, users(:taro).name
      assert_not hidden.reload.read?
      assert_predicate visible.reload, :read?
    end

    it 'ブロック解除後は以前の通知も表示し、既読にする' do
      user = users(:hanako)
      user.block_user!(users(:taro))
      hidden = users(:taro).follow(posts(:hanako_first))
      user.unblock_user!(users(:taro))
      sign_in user

      get notifications_path

      assert_includes response.body, users(:taro).name
      assert_predicate hidden.reload, :read?
    end
  end
end
