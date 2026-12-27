# frozen_string_literal: true

require 'test_helper'

describe UsersController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '未ログインならログイン画面に移動する' do
      get users_path

      assert_redirected_to new_user_session_path
    end

    it 'ログインすると歌人一覧を閲覧できる' do
      sign_in users(:hanako)

      get users_path

      assert_response :success
      assert_includes response.body, users(:taro).name
    end

    it 'ブロックした歌人も歌人一覧に名前を表示するが、短歌は表示しない' do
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

    it '歌人ページに歌人名とその歌人の短歌を表示する' do
      get user_path(user)

      assert_response :success
      assert_includes response.body, user.name
      assert_includes response.body, posts(:hanako_first).tanka
    end

    it 'アイコン未設定ならプロフィールとOGPに既定のロゴを使う' do
      get user_path(user)

      assert_select 'img[src="/icons/utakata.png"]'
      assert_select 'meta[property="og:image"][content=?]', "#{request.base_url}/icons/utakata.png"
    end

    it '設定したアイコンをプロフィールとOGPに使う' do
      user.update!(avatar_file_name: 'avatar.png', avatar_content_type: 'image/png')

      get user_path(user)

      assert_select 'img[src*="avatar.png"]'
      assert_select 'meta[property="og:image"][content*="avatar.png"]'
    end

    it 'マイページからプロフィール編集と「ブロックした歌人」を開ける' do
      sign_in user
      get user_path(user)

      assert_select 'a[href=?]', edit_profile_path
      assert_select 'a[href=?]', blocks_path
    end

    it 'マイページには自分をブロックする操作を表示しない' do
      sign_in user

      get user_path(user)

      assert_select 'form[action=?]', blocks_path(user_id: user.id), count: 0
    end

    it 'ログインすると他の歌人のページからその歌人をブロックできる' do
      sign_in user

      get user_path(other)

      assert_select 'form[action=?]', blocks_path(user_id: other.id)
    end

    it '他の歌人のページにはプロフィール編集と「ブロックした歌人」へのリンクを表示しない' do
      sign_in user

      get user_path(other)

      assert_select 'a[href=?]', edit_profile_path, count: 0
      assert_select 'a[href=?]', blocks_path, count: 0
    end

    it '未ログインならプロフィール編集とブロック操作を表示しない' do
      get user_path(other)

      assert_select 'a[href=?]', edit_profile_path, count: 0
      assert_select 'form[action=?]', blocks_path(user_id: other.id), count: 0
    end

    it 'ブロック中も名前と自己紹介は読めるが短歌は読めない' do
      user.block_user!(other)
      sign_in user

      get user_path(other)

      assert_includes response.body, other.name
      assert_includes response.body, other.profile
      assert_not_includes response.body, posts(:taro_first).tanka
    end

    it 'ブロックした歌人のページではフォローとブロックの代わりに「ブロックを解除」を表示する' do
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

    it '他の歌人のフォロー数とフォロワー数には、自分がブロックした歌人を含めない' do
      third = users(:jiro)
      other.follow(third)
      third.follow(other)
      user.block_user!(other)
      sign_in user

      get user_path(third)

      assert_select 'a[href=?]', users_user_followees_path(third), text: /0/
      assert_select 'a[href=?]', users_user_followers_path(third), text: /0/
    end

    it '他の歌人の短歌でも、自分がブロックした歌人からのいいねは数えない' do
      target = posts(:jiro_first)
      other.follow(target)
      user.block_user!(other)
      sign_in user

      get user_path(users(:jiro))

      assert_select "#favorites_count_post_#{target.id}", text: '0'
    end

    it '第三者が歌人ページを見ると、互いのフォローはブロック後も件数に含まれる' do
      user.follow(other)
      other.follow(user)
      user.block_user!(other)
      sign_in users(:jiro)

      get user_path(user)

      assert_select 'a[href=?]', users_user_followees_path(user), text: /1/
      assert_select 'a[href=?]', users_user_followers_path(user), text: /1/
    end

    it '第三者には、ブロックした歌人からのいいねも合計に含めて表示する' do
      target = posts(:hanako_first)
      other.follow(target)
      user.block_user!(other)
      sign_in users(:jiro)

      get user_path(user)

      assert_select "#favorites_count_post_#{target.id}", text: '1'
    end
  end
end
