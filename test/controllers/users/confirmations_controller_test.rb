# frozen_string_literal: true

require 'test_helper'

describe Users::ConfirmationsController do
  include Devise::Test::IntegrationHelpers

  describe '#show' do
    it '確認トークンが不正な場合はトップページへ遷移する' do
      get user_confirmation_path(confirmation_token: 'invalid-token')

      assert_redirected_to root_path
    end

    it '確認用のリンクを開くとメールアドレスが確認済みになり、自動でログインする' do
      user = User.new(name: '小川みどり', email: 'unconfirmed@example.com', password: 'password')
      user.skip_confirmation_notification!
      user.save!

      get user_confirmation_path(confirmation_token: user.confirmation_token)

      assert_redirected_to root_path
      assert_predicate user.reload, :confirmed?
      get edit_user_registration_path

      assert_select 'input[name="user[email]"][value=?]', user.email
    end
  end

  describe '#new' do
    it 'トップページへ遷移する' do
      get new_user_confirmation_path

      assert_redirected_to root_path
    end
  end
end
