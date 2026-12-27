# frozen_string_literal: true

require 'test_helper'

describe ProfilesController do
  include Devise::Test::IntegrationHelpers

  let(:user) { users(:hanako) }

  describe '#edit' do
    it 'アイコンを選ぶとプロフィールを自動送信するようフォームを設定する' do
      sign_in user
      get edit_profile_path

      assert_select 'form[action=?][enctype="multipart/form-data"][data-controller="user"]', profile_path do
        assert_select '#user_avatar[data-action="change->user#submit"]'
        assert_select 'input[type="submit"][data-user-target="submit"]'
      end
    end

    it '未ログインならログイン画面に移動する' do
      get edit_profile_path

      assert_redirected_to new_user_session_path
    end
  end

  describe '#update' do
    it 'パスワードを入力せずに名前・自己紹介・Xアカウントを変更してマイページに戻る' do
      sign_in user
      profile = { name: 'みずの花子', profile: '旅先で出会った風景を詠みます。', twitter_id: '@hanako' }

      patch profile_path, params: { user: profile }, as: :turbo_stream

      assert_redirected_to user_path(user), status: :see_other
      assert_equal %w[みずの花子 旅先で出会った風景を詠みます。 hanako], user.reload.attributes.values_at('name', 'profile', 'twitter_id')
    end

    it 'プロフィール編集ではメールアドレスを変更できない' do
      sign_in user
      original_email = user.email

      patch profile_path, params: { user: { name: 'みずの花子', email: 'changed@example.com' } }

      assert_equal 'みずの花子', user.reload.name
      assert_equal original_email, user.email
    end

    it '他の歌人のIDを指定しても自分のプロフィールだけが変わる' do
      sign_in user
      other = users(:taro)
      original_name = other.name

      patch profile_path, params: { user: { id: other.id, name: 'みずの花子' } }

      assert_equal 'みずの花子', user.reload.name
      assert_equal original_name, other.reload.name
    end

    it 'Xアカウントの形式が不正ならトーストで知らせる' do
      sign_in user
      patch profile_path, params: { user: { twitter_id: 'utakata@tanka' } }, as: :turbo_stream

      assert_response :unprocessable_content
      assert_select 'turbo-stream[action="replace"][target="toast"] [role="alert"]', text: /Xアカウント/
    end

    it '名前が空でも編集画面に入力中の自己紹介を残す' do
      sign_in user
      patch profile_path, params: { user: { name: '', profile: '散歩しながら短歌を詠んでいます。' } }

      assert_response :unprocessable_content
      assert_select 'textarea#user_profile', text: '散歩しながら短歌を詠んでいます。'
    end

    it '未ログインならログイン画面に移動する' do
      patch profile_path, params: { user: { name: '変更' } }

      assert_redirected_to new_user_session_path
    end
  end
end
