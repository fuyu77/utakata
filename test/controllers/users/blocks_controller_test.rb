# frozen_string_literal: true

require 'test_helper'

describe Users::BlocksController do
  include Devise::Test::IntegrationHelpers

  let(:user) { users(:hanako) }
  let(:other) { users(:taro) }

  describe '#create' do
    it '歌人ページでブロックすると、その場で短歌が消えて解除ボタンが表示される' do
      sign_in user
      post user_block_path(other), as: :turbo_stream

      assert_response :success
      assert_select 'turbo-stream[action="replace"][target=?] form[action=?]',
                    "poet_page_user_#{other.id}", user_block_path(other, from: 'profile')
      assert_not_includes response.body, posts(:taro_first).tanka
    end

    it 'ブロックすると確認画面を閉じて完了メッセージを表示する' do
      sign_in user
      post user_block_path(other), as: :turbo_stream

      assert_select 'turbo-stream[action="remove"][target="block-confirmation"]'
      assert_select 'turbo-stream[target="toast"] [role="alert"]'
    end

    it 'ブロックした歌人からの通知を未読件数から差し引く' do
      other.follow(user)
      users(:jiro).follow(user)
      sign_in user

      post user_block_path(other), as: :turbo_stream

      assert_select 'turbo-stream[action="update"][target="notifications-count"] template', text: '1'
    end

    it 'HTMLでブロックしたときは歌人ページに戻って完了を知らせる' do
      sign_in user
      post user_block_path(other)

      assert_redirected_to user_path(other)
      assert_predicate flash[:notice], :present?
    end

    it '未ログインならログイン画面に移動する' do
      post user_block_path(other)

      assert_redirected_to new_user_session_path
    end
  end

  describe '#destroy' do
    it '一覧から解除しても他の歌人が設定したブロックは残る' do
      user.block_user!(other)
      users(:jiro).block_user!(other)
      sign_in user

      delete user_block_path(other)

      assert_redirected_to blocks_path, status: :see_other
      assert_empty user.blocks
      assert users(:jiro).blocks.exists?(blocked_user: other)
    end

    it '歌人ページから解除すると同じページに短歌とフォロー状態が戻る' do
      user.follow(other)
      user.block_user!(other)
      sign_in user

      delete user_block_path(other, from: 'profile'), as: :turbo_stream

      assert_redirected_to user_path(other), status: :see_other
      follow_redirect!

      assert_includes response.body, posts(:taro_first).tanka
      assert_select 'a[href=?][aria-pressed="true"]', user_relationship_path(other)
    end

    it '未ログインならログイン画面に移動する' do
      delete user_block_path(other)

      assert_redirected_to new_user_session_path
    end
  end
end
