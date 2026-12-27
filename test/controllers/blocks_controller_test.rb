# frozen_string_literal: true

require 'test_helper'

describe BlocksController do
  include Devise::Test::IntegrationHelpers

  let(:user) { users(:hanako) }
  let(:other) { users(:taro) }

  describe '#index' do
    it '自分がブロックした歌人だけに解除フォームを表示する' do
      user.block_user!(other)
      other.block_user!(users(:jiro))
      sign_in user

      get blocks_path

      assert_select 'a[href=?]', user_path(other), text: other.name
      assert_select 'form[action=?]', user_block_path(other)
      assert_select 'form[action=?]', user_block_path(users(:jiro)), count: 0
    end

    it '未ログインならログイン画面に移動する' do
      get blocks_path

      assert_redirected_to new_user_session_path
    end
  end
end
