# frozen_string_literal: true

require 'test_helper'

describe UsersController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '未ログインの場合はログイン画面へ遷移する' do
      get users_path

      assert_redirected_to new_user_session_path
    end

    it 'ユーザー一覧を表示する' do
      sign_in users(:hanako)

      get users_path

      assert_response :success
      assert_includes response.body, users(:taro).name
    end

    it 'ブロック中の歌人も一覧からページを開ける' do
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get users_path

      assert_select 'a[href=?]', user_path(users(:taro)), text: users(:taro).name
      assert_not_includes response.body, posts(:taro_first).tanka
    end
  end

  describe '#show' do
    let(:user) { users(:hanako) }
    let(:other) { users(:taro) }

    it '歌人の名前と投稿を表示する' do
      get user_path(user)

      assert_response :success
      assert_includes response.body, user.name
      assert_includes response.body, posts(:hanako_first).tanka
    end

    it '画像未設定なら既定のロゴをプロフィールとOGPに使う' do
      get user_path(user)

      assert_select 'img[src="/icons/utakata.png"]'
      assert_select 'meta[property="og:image"][content=?]', "#{request.base_url}/icons/utakata.png"
    end

    it '画像を設定していればプロフィールとOGPに使う' do
      user.update!(avatar_file_name: 'avatar.png', avatar_content_type: 'image/png')

      get user_path(user)

      assert_select 'img[src*="avatar.png"]'
      assert_select 'meta[property="og:image"][content*="avatar.png"]'
    end

    it 'マイページにはプロフィール編集とブロック一覧へのリンクを表示し、自分はブロックできない' do
      sign_in user
      get user_path(user)

      assert_select 'a[href=?]', edit_profile_path
      assert_select 'a[href=?]', blocks_path
      assert_select 'form[action=?]', blocks_path(user_id: user.id), count: 0
    end

    it '他の歌人にはブロック操作を表示し、本人用のリンクを表示しない' do
      sign_in user
      get user_path(other)

      assert_select 'form[action=?]', blocks_path(user_id: other.id)
      assert_select 'a[href=?]', edit_profile_path, count: 0
      assert_select 'a[href=?]', blocks_path, count: 0
    end

    it '未ログインならプロフィール編集とブロック操作を表示しない' do
      get user_path(other)

      assert_select 'a[href=?]', edit_profile_path, count: 0
      assert_select 'form[action=?]', blocks_path(user_id: other.id), count: 0
    end

    it 'ブロック中も名前と自己紹介は読めるが短歌は読めない' do
      other.update!(profile: '海のそばで暮らしています。')
      user.block_user!(other)
      sign_in user

      get user_path(other)

      assert_includes response.body, other.name
      assert_includes response.body, other.profile
      assert_not_includes response.body, posts(:taro_first).tanka
    end

    it 'ブロック中はフォロー操作の代わりに解除操作を表示する' do
      user.block_user!(other)
      sign_in user

      get user_path(other)

      assert_select 'form[action=?]', block_path(other, from: 'profile')
      assert_select 'form[action=?]', blocks_path(user_id: other.id), count: 0
      assert_select 'a[href=?]', relationships_path(user_id: other.id), count: 0
    end

    it 'ブロック中はフォロー関係へのリンクを表示しない' do
      user.block_user!(other)
      sign_in user

      get user_path(other)

      assert_select 'a[href=?]', users_user_followees_path(other), count: 0
      assert_select 'a[href=?]', users_user_followers_path(other), count: 0
    end

    it '第三者のページでも閲覧者がブロックした歌人をフォロー・フォロワー・いいねの件数から除く' do
      third = users(:jiro)
      other.follow(third)
      third.follow(other)
      other.follow(posts(:jiro_first))
      user.block_user!(other)
      sign_in user

      get user_path(third)

      assert_select 'a[href=?]', users_user_followees_path(third), text: /0/
      assert_select 'a[href=?]', users_user_followers_path(third), text: /0/
      assert_select "#favorites_count_post_#{posts(:jiro_first).id}", text: '0'
    end

    it 'ページの本人がブロックしていても第三者にはフォロー・フォロワー・いいねの件数を表示する' do
      user.follow(other)
      other.follow(user)
      other.follow(posts(:hanako_first))
      user.block_user!(other)
      sign_in users(:jiro)

      get user_path(user)

      assert_select 'a[href=?]', users_user_followees_path(user), text: /1/
      assert_select 'a[href=?]', users_user_followers_path(user), text: /1/
      assert_select "#favorites_count_post_#{posts(:hanako_first).id}", text: '1'
    end
  end
end
