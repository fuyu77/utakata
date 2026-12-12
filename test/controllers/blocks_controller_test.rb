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

  it 'ブロック時は一度だけ運営に通知し、フィードに戻る' do
    sign_in user
    assert_enqueued_email_with BlockMailer, :created, args: [user.id, other.id] do
      post blocks_path(user_id: other.id), headers: native_headers, as: :turbo_stream
    end

    assert_redirected_to root_path(reset_after_block: 1)
    assert_no_enqueued_emails { post blocks_path(user_id: other.id) }
  end

  it 'Webでは通常のトップページに戻る' do
    sign_in user
    post blocks_path(user_id: other.id)

    assert_redirected_to root_path
  end

  it '運営宛のメールにブロックした人のIDと対象のURLを含める' do
    previous_options = ActionMailer::Base.default_url_options
    ActionMailer::Base.default_url_options = { host: 'example.com' }
    mail = BlockMailer.created(user.id, other.id)

    assert_equal ['utakatanka@gmail.com'], mail.to
    assert_includes mail.body.decoded, user.id.to_s
    assert_includes mail.body.decoded, user_path(other)
  ensure
    ActionMailer::Base.default_url_options = previous_options
  end

  it '自分のブロックだけを一覧から解除できる' do
    sign_in user
    user.block_user!(other)
    users(:jiro).block_user!(other)
    get blocks_path

    assert_select 'form[action=?]', block_path(other)
    delete block_path(other)
    follow_redirect!

    assert_includes response.body, 'ブロックした歌人はいません'
    assert users(:jiro).blocks.exists?(blocked_user: other)
  end

  it '歌人のその他メニューからブロックの確認画面を開き、確定時だけ送信する' do
    sign_in user
    get user_path(other)

    assert_select '.poet-signature.horizontal button[popovertarget="poet-profile"]', text: 'プロフィール'
    assert_select '#poet-profile[popover] button[data-bs-target="#block-confirmation"]', text: 'この歌人をブロック'
    assert_select '#block-confirmation #block-title', text: "#{other.name}さんをブロックしますか？"
    assert_select '#block-confirmation form[action=?] button[type="submit"]', blocks_path(user_id: other.id)
  end

  it '未ログインではブロック操作を表示しない' do
    get user_path(other)

    assert_select '[data-bs-target="#block-confirmation"]', count: 0
    assert_select '#block-confirmation', count: 0
  end

  it 'Webの設定とiOSのマイページから一覧を開ける' do
    sign_in user
    get edit_user_registration_path

    assert_select 'a[href=?]', blocks_path
    get user_path(user), headers: native_headers

    assert_select '.hotwire-native-only a[href=?]', blocks_path
  end
end
