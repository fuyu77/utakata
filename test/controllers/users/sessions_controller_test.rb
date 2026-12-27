# frozen_string_literal: true

require 'test_helper'

describe Users::SessionsController do
  include Devise::Test::IntegrationHelpers

  describe '#create' do
    it 'ログイン後はトップページへ移動して本人の設定を開ける' do
      post user_session_path,
           params: { user: { email: users(:hanako).email, password: 'password' } }

      assert_redirected_to root_path
      get edit_user_registration_path

      assert_response :success
    end
  end

  describe '#destroy' do
    it 'ログアウト後はトップページへ移動し、設定には再ログインが必要になる' do
      sign_in users(:hanako)

      delete destroy_user_session_path

      assert_redirected_to root_path
      get edit_user_registration_path

      assert_redirected_to new_user_session_path
    end
  end
end
