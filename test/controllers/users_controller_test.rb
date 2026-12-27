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
  end

  describe '#show' do
    let(:user) { users(:hanako) }
    let(:other) { users(:taro) }

    it '画像未設定の歌人には既定のロゴを表示し、OGPにその絶対URLを使う' do
      get user_path(users(:hanako))

      assert_select '.poet-signature img[src="/icons/utakata.png"]'
      assert_select 'meta[property="og:image"][content=?]', "#{request.base_url}/icons/utakata.png"
    end

    it '歌人が設定した画像をプロフィールとOGPに使う' do
      user.update!(avatar_file_name: 'avatar.png', avatar_content_type: 'image/png')
      path = user.avatar.url(:original)

      get user_path(user)

      assert_includes path, 'avatar.png'
      assert_select '.poet-signature img[src=?]', path
      assert_select 'meta[property="og:image"][content=?]', "#{request.base_url}#{path}"
    end

    it 'ユーザーと投稿を表示する' do
      get user_path(user)

      assert_response :success
      assert_includes response.body, user.name
      assert_includes response.body, posts(:hanako_first).tanka
    end

    it '自己紹介と件数はメニューを開かずに読める' do
      other.update!(profile: '海の近くで暮らしています。')
      get user_path(other)

      assert_select '.poet-page > .poet-description p', text: other.profile
      assert_select '.poet-signature > .poet-counts' do
        assert_select 'a[href=?] span', users_user_followees_path(other), text: '0'
        assert_select 'a[href=?] span', users_user_followers_path(other), text: '0'
        assert_select 'div span', text: '1'
      end
    end

    it 'Webの本人の歌人ページにだけプロフィール編集を表示する' do
      get user_path(user)

      assert_select 'a[href=?]', edit_profile_path, count: 0
      sign_in user
      get user_path(users(:taro))

      assert_select 'a[href=?]', edit_profile_path, count: 0
      get user_path(user)

      assert_select '.poet-signature a[href=?][aria-label="プロフィール編集"]', edit_profile_path, text: '編集' do
        assert_select 'i.bi-pencil[aria-hidden="true"]'
      end
    end

    it 'Webではマイページのその他メニューからブロック一覧を開ける' do
      sign_in user
      get user_path(user)

      assert_select '.poet-signature .poet-more', text: 'その他'
      assert_select '.poet-signature .dropdown-menu a[href=?]', blocks_path, text: 'ブロックした歌人'
      assert_select 'a[href=?]', blocks_path, count: 1
    end

    it 'その他メニューにブロック確認画面へのボタンを置き、確認画面に送信フォームを表示する' do
      sign_in user
      get user_path(other)

      assert_select '.poet-signature.horizontal button[data-bs-toggle="dropdown"]', text: 'その他'
      assert_select '.dropdown-menu button[data-bs-target="#block-confirmation"]', text: '短歌と通知をブロック'
      assert_select '#block-confirmation #block-title', text: "#{other.name}さんの短歌と通知をブロックしますか？"
      assert_select '#block-description p', count: 2
      assert_select '#block-description p', text: 'この歌人の短歌と通知が、あなたの画面に表示されなくなります。'
      assert_select '#block-description p', text: '相手は引き続きあなたの短歌を読めます。'
      assert_select '#block-confirmation form[action=?] button[type="submit"]', blocks_path(user_id: other.id)
    end

    it '自分の歌人ページにはブロックボタンを表示しない' do
      sign_in user
      get user_path(user)

      assert_response :success
      assert_select '[data-bs-target="#block-confirmation"]', count: 0
      assert_select '#block-confirmation', count: 0
    end

    it '未ログインではブロック操作を表示しない' do
      get user_path(other)

      assert_select '[data-bs-target="#block-confirmation"]', count: 0
      assert_select '#block-confirmation', count: 0
    end
  end
end
