# frozen_string_literal: true

require 'test_helper'

describe ProfilesController do
  include Devise::Test::IntegrationHelpers

  let(:user) { users(:hanako) }

  it '未ログインの場合は編集にも更新にもログインが必要になる' do
    get edit_profile_path

    assert_redirected_to new_user_session_path
    patch profile_path, params: { user: { name: '変更' } }

    assert_redirected_to new_user_session_path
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

  it 'アイコンを選ぶとプロフィールを送信できる' do
    sign_in user
    get edit_profile_path

    assert_select 'form[action=?][enctype="multipart/form-data"][data-controller="user"]', profile_path do
      assert_select '#user_avatar[data-action="change->user#submit"]'
      assert_select 'input[type="submit"][data-user-target="submit"]'
    end
  end

  it '現在のパスワードなしでプロフィールを変更し、マイページに戻る' do
    sign_in user
    patch profile_path, params: { user: { name: '花子', profile: '春の歌', twitter_id: '@hanako' } }, as: :turbo_stream

    assert_redirected_to user_path(user), status: :see_other
    assert_equal %w[花子 春の歌 hanako], user.reload.attributes.values_at('name', 'profile', 'twitter_id')
  end

  it 'プロフィールの更新ではメールや他人の情報を変更できない' do
    sign_in user
    other = users(:taro)
    original_name = other.name
    original_email = user.email
    patch profile_path, params: { user: { id: other.id, name: '本人', email: 'changed@example.com' } }

    assert_equal '本人', user.reload.name
    assert_equal original_email, user.email
    assert_equal original_name, other.reload.name
  end

  it 'Xアカウントの形式が不正ならトーストで知らせる' do
    sign_in user
    patch profile_path, params: { user: { twitter_id: 'utakata@tanka' } }, as: :turbo_stream

    assert_response :unprocessable_content
    assert_select 'turbo-stream[action="replace"][target="toast"] .toast-body', text: /Xアカウントの形式が正しくありません/
  end

  it 'HTMLの更新エラー時も入力内容を保持して編集画面を表示する' do
    sign_in user
    patch profile_path, params: { user: { name: '', profile: '書きかけの自己紹介' } }

    assert_response :unprocessable_content
    assert_select 'textarea#user_profile', text: '書きかけの自己紹介'
    assert_select 'a[href=?]', user_path(user), text: 'キャンセル'
  end
end
