# frozen_string_literal: true

require 'test_helper'

describe BlocksController do
  include Devise::Test::IntegrationHelpers
  include ActionMailer::TestHelper

  let(:user) { users(:hanako) }
  let(:other) { users(:taro) }

  describe '#index' do
    it 'ブロック一覧のアイコンと歌人名から歌人ページを開ける' do
      sign_in user
      user.block_user!(other)
      get blocks_path

      assert_select '.list-group-item a[href=?]', user_path(other) do
        assert_select 'img[alt=""]'
        assert_select 'span', text: other.name
      end
    end
  end

  describe '#create' do
    it 'ブロック後は歌人ページを移動せずに短歌を隠し、解除ボタンを表示する' do
      sign_in user
      post blocks_path(user_id: other.id), as: :turbo_stream

      assert_response :success
      assert_select 'turbo-stream[action="replace"][target=?] button', "poet_page_user_#{other.id}", text: 'ブロックを解除'
      assert_not_includes response.body, posts(:taro_first).tanka
    end

    it 'ブロック時に確認画面を取り除き、未読件数と完了メッセージを更新する' do
      other.follow(user)
      users(:jiro).follow(user)
      sign_in user
      post blocks_path(user_id: other.id), as: :turbo_stream

      assert_select 'turbo-stream[action="remove"][target="block-confirmation"]'
      assert_select 'turbo-stream[action="update"][target="notifications-count"] template', text: '1'
      assert_select 'turbo-stream[target="toast"] .toast-body', text: 'ブロックしました'
    end

    it 'ブロック時にメールを送信しない' do
      sign_in user
      assert_no_emails do
        post blocks_path(user_id: other.id), as: :turbo_stream
      end

      assert user.blocks.exists?(blocked_user: other)
    end

    it 'HTMLでもブロックした歌人のページに戻る' do
      sign_in user
      post blocks_path(user_id: other.id)

      assert_redirected_to user_path(other)
      assert_equal 'ブロックしました', flash[:notice]
    end
  end

  describe '一覧からブロックを解除する' do
    it '自分のブロックだけを一覧から解除できる' do
      sign_in user
      user.block_user!(other)
      users(:jiro).block_user!(other)
      get blocks_path

      assert_select 'form[action=?] button', block_path(other), text: 'ブロックを解除'
      delete block_path(other)
      follow_redirect!

      assert_includes response.body, 'ブロックした歌人はいません'
      assert users(:jiro).blocks.exists?(blocked_user: other)
    end
  end

  describe '操作できる画面とログイン条件' do
    it '設定画面と他人の歌人ページにはブロック一覧へのリンクを表示しない' do
      sign_in user
      get edit_user_registration_path

      assert_select 'a[href=?]', blocks_path, count: 0
      get user_path(other)

      assert_select 'a[href=?]', blocks_path, count: 0
    end

    it '未ログインでは一覧・作成・解除にログインが必要になる' do
      get blocks_path

      assert_redirected_to new_user_session_path
      post blocks_path(user_id: other.id)

      assert_redirected_to new_user_session_path
      delete block_path(other)

      assert_redirected_to new_user_session_path
    end
  end
end
