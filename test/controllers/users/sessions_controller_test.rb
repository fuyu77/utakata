# frozen_string_literal: true

require 'test_helper'

describe Users::SessionsController do
  include Devise::Test::IntegrationHelpers

  describe '#create' do
    it 'トップページへ遷移する' do
      post user_session_path,
           params: { user: { email: users(:hanako).email, password: 'password' } }

      assert_redirected_to root_path
    end
  end

  describe '#destroy' do
    it 'トップページへ遷移する' do
      sign_in users(:hanako)

      delete destroy_user_session_path

      assert_redirected_to root_path
    end
  end
end
