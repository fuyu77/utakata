# frozen_string_literal: true

require 'test_helper'

describe NotificationsController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it 'フォローの通知から相手の歌人ページを開ける' do
      users(:taro).follow(users(:hanako))
      sign_in users(:hanako)

      get notifications_path

      assert_response :success
      assert_select 'a[href=?]', user_path(users(:taro)), text: users(:taro).name
    end

    it 'いいねの通知では歌人名から歌人ページ、短歌の冒頭5文字から「いいねした人」を開ける' do
      target = posts(:hanako_first)
      users(:taro).follow(target)
      sign_in users(:hanako)

      get notifications_path

      assert_select 'a[href=?]', user_path(users(:taro)), text: users(:taro).name
      assert_select 'a[href=?]', posts_post_followers_path(target), text: '春の駅改札…'
    end

    it '通知を開くと自分宛てのフォローといいねがどちらも既読になる' do
      follow = users(:taro).follow(users(:hanako))
      like = users(:jiro).follow(posts(:hanako_first))
      sign_in users(:hanako)

      get notifications_path

      assert_predicate follow.reload, :read?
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

    it 'ブロックした歌人からの通知は隠し、他の歌人からの通知だけを既読にする' do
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

    it 'ブロックを解除すると、ブロック中に届いたいいねも表示して既読にする' do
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
