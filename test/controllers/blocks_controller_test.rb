# frozen_string_literal: true

require 'test_helper'

describe BlocksController do
  include Devise::Test::IntegrationHelpers
  include ActionMailer::TestHelper

  let(:user) { users(:hanako) }
  let(:other) { users(:taro) }
  let(:native_headers) { { 'User-Agent' => 'Utakata Hotwire Native iOS; Turbo Native iOS;' } }

  it '未ログインでは一覧・作成・解除にログインが必要になる' do
    get blocks_path

    assert_redirected_to new_user_session_path
    post blocks_path(user_id: other.id)

    assert_redirected_to new_user_session_path
    delete block_path(other)

    assert_redirected_to new_user_session_path
  end

  it '自分の歌人ページにはブロックボタンを表示しない' do
    sign_in user
    get user_path(user)

    assert_response :success
    assert_select '[data-bs-target="#block-confirmation"]', count: 0
    assert_select '#block-confirmation', count: 0
  end

  it 'ブロック時にメールを送信しない' do
    sign_in user
    assert_no_emails do
      post blocks_path(user_id: other.id), headers: native_headers, as: :turbo_stream
    end

    assert user.blocks.exists?(blocked_user: other)
  end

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

  it 'HTMLでもブロックした歌人のページに戻る' do
    sign_in user
    post blocks_path(user_id: other.id)

    assert_redirected_to user_path(other)
    assert_equal 'ブロックしました', flash[:notice]
  end

  it 'ブロック一覧のアイコンと歌人名から歌人ページを開ける' do
    sign_in user
    user.block_user!(other)
    get blocks_path

    assert_select '.list-group-item a[href=?]', user_path(other) do
      assert_select 'img[alt=""]'
      assert_select 'span', text: other.name
    end
  end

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

  it '歌人のその他メニューからブロックの確認画面を開き、確定時だけ送信する' do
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

  it '自己紹介と件数はメニューを開かずに読める' do
    other.update!(profile: '海の近くで暮らしています。')
    get user_path(other)

    assert_select '.poet-page > .poet-description p', text: other.profile
    assert_select '.poet-signature > .poet-counts' do
      assert_select 'a[href=?] span', users_user_followees_path(other), text: other.following_by_type_count('User').to_s
      assert_select 'a[href=?] span', users_user_followers_path(other), text: other.followers_count.to_s
      assert_select 'div span', text: other.posts.count.to_s
    end
  end

  it '未ログインではブロック操作を表示しない' do
    get user_path(other)

    assert_select '[data-bs-target="#block-confirmation"]', count: 0
    assert_select '#block-confirmation', count: 0
  end

  it 'Webではマイページのその他メニューからブロック一覧を開ける' do
    sign_in user
    get user_path(user)

    assert_select '.poet-signature .poet-more', text: 'その他'
    assert_select '.poet-signature .dropdown-menu a[href=?]', blocks_path, text: 'ブロックした歌人'
    assert_select 'a[href=?]', blocks_path, count: 1
  end

  it '設定画面と他人の歌人ページにはブロック一覧へのリンクを表示しない' do
    sign_in user
    get edit_user_registration_path

    assert_select 'a[href=?]', blocks_path, count: 0
    get user_path(other)

    assert_select 'a[href=?]', blocks_path, count: 0
  end

  it 'iOSのマイページから引き続きブロック一覧を開ける' do
    sign_in user
    get user_path(user), headers: native_headers

    assert_select '.hotwire-native-only a[href=?]', blocks_path
    assert_select '.poet-more', count: 0
  end
end
