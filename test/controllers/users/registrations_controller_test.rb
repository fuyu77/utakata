# frozen_string_literal: true

require 'test_helper'

describe Users::RegistrationsController do
  include Devise::Test::IntegrationHelpers

  describe '#create' do
    it 'ユーザーを登録する' do
      previous_options = ActionMailer::Base.default_url_options
      ActionMailer::Base.default_url_options = { host: 'example.com' }

      begin
        assert_difference 'User.count', 1 do
          post user_registration_path, params: {
            user: {
              name: '新規ユーザー',
              email: 'new-user@example.com',
              password: 'password',
              password_confirmation: 'password'
            }
          }
        end
      ensure
        ActionMailer::Base.default_url_options = previous_options
      end

      assert_redirected_to root_path
      assert_not User.find_by!(email: 'new-user@example.com').confirmed?
    end
  end

  describe '#edit' do
    it '本人のメールアドレスとパスワードの変更、退会の操作を提供する' do
      sign_in users(:hanako)
      get edit_user_registration_path

      assert_select 'input[name="user[email]"][value=?]', users(:hanako).email
      assert_select 'input[name="user[password]"]'
      assert_select 'a[href=?][data-turbo-method="delete"]', user_registration_path
    end

    it 'プロフィールの入力欄とブロック一覧へのリンクは表示しない' do
      sign_in users(:hanako)
      get edit_user_registration_path

      assert_select '#user_avatar, #user_name, #user_profile, #user_twitter_id', count: 0
      assert_select 'a[href=?]', blocks_path, count: 0
    end
  end

  describe '#update' do
    it '現在のパスワードなしでパスワードを更新する' do
      user = users(:hanako)
      sign_in user

      patch user_registration_path,
            params: { user: { password: 'changed-password', password_confirmation: 'changed-password' } }

      assert_redirected_to edit_user_registration_path
      assert user.reload.valid_password?('changed-password')
    end

    it '更新に失敗した場合はバリデーションエラーをトーストで表示する' do
      user = users(:hanako)
      sign_in user

      patch user_registration_path,
            params: { user: { password: 'short' } },
            headers: { 'Accept' => Mime[:turbo_stream].to_s }

      assert_response :unprocessable_content
      assert_select 'turbo-stream[action="replace"][target="toast"]'
      assert_select '[role="alert"]', text: /パスワード/
    end
  end

  describe '#destroy' do
    it 'ユーザーを削除してトップページへ遷移する' do
      user = users(:hanako)
      sign_in user

      assert_difference 'User.count', -1 do
        delete user_registration_path
      end

      assert_redirected_to root_path
    end
  end
end
