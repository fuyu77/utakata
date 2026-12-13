# frozen_string_literal: true

require 'test_helper'

describe UsersController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '未ログインの場合はログイン画面へ遷移する' do
      get users_path

      assert_redirected_to new_user_session_path
    end

    it 'ユーザー一覧を表示する' do
      sign_in users(:hanako)

      get users_path

      assert_response :success
      assert_includes response.body, users(:taro).name
    end
  end

  describe '#show' do
    it '画像未設定の歌人には既定のロゴを表示し、OGPにその絶対URLを使う' do
      get user_path(users(:hanako))

      assert_select '.poet-signature img[src="/icons/utakata.png"]'
      assert_select 'meta[property="og:image"][content=?]', "#{request.base_url}/icons/utakata.png"
    end

    it '歌人が設定した画像をプロフィールとOGPに使う' do
      user = users(:hanako)
      user.update!(avatar_file_name: 'avatar.png', avatar_content_type: 'image/png')
      path = user.avatar.url(:original)

      get user_path(user)

      assert_includes path, 'avatar.png'
      assert_select '.poet-signature img[src=?]', path
      assert_select 'meta[property="og:image"][content=?]', "#{request.base_url}#{path}"
    end

    it 'ユーザーと投稿を表示する' do
      user = users(:hanako)

      get user_path(user)

      assert_response :success
      assert_includes response.body, user.name
      assert_includes response.body, posts(:hanako_first).tanka
    end

    it 'iOSの歌人ページでXとプロフィール内の外部・内部リンクの遷移先を保持する' do
      sign_in users(:taro)
      user = users(:hanako)
      links = ['https://example.org/blog', post_url(posts(:taro_first)), user_url(users(:taro))]
      user.update!(twitter_id: 'hanako', profile: links.join("\n"))

      get user_path(user), headers: { 'User-Agent' => 'Utakata Hotwire Native iOS; Turbo Native iOS;' }

      assert_response :success
      assert_select '.poet-signature a[href="https://x.com/hanako"][target="_blank"][rel~="noopener"]'
      links.each do |url|
        assert_select '.poet-description a[href=?][target="_blank"][rel~="noopener"]', url
      end
      assert_select 'a.tanka-link[href=?]', post_path(posts(:hanako_first))
    end

    it 'iOSアプリでは自分のページにログアウト導線を表示する' do
      user = users(:hanako)
      sign_in user

      get user_path(user), headers: { 'User-Agent' => 'Utakata Hotwire Native iOS; Turbo Native iOS;' }

      assert_response :success
      assert_select '.hotwire-native-only a[href=?]', destroy_user_session_path, text: 'ログアウト'
    end
  end
end
