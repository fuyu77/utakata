# frozen_string_literal: true

require 'test_helper'

describe ApplicationHelper do
  include ApplicationHelper

  describe '#title' do
    it 'ページ名をサイト名の前に付ける' do
      assert_match(/\A春の歌 .*Utakata/, title('春の歌'))
    end

    it 'ページ名が空ならサイト名から始める' do
      assert_match(/\AUtakata/, title(' '))
    end
  end

  describe '#meta_description' do
    it 'トップページではサイト共通の説明を使う' do
      @request.path = root_path

      description = meta_description('ページ固有の説明')

      assert_predicate description, :present?
      assert_not_includes description, 'ページ固有の説明'
    end

    it '他のページでは指定された説明を使う' do
      @request.path = posts_path

      assert_equal 'ページ固有の説明', meta_description('ページ固有の説明')
    end
  end

  describe '#og_image_url' do
    it 'サイト内のパスを絶対URLにする' do
      assert_equal "#{request.base_url}/icons/logo.png", og_image_url('/icons/logo.png')
    end

    it 'プロトコルが省略されていればhttpsを補う' do
      assert_equal 'https://cdn.example.com/image.png', og_image_url('//cdn.example.com/image.png')
    end

    it '画像がなければnilを返す' do
      assert_nil og_image_url('')
    end
  end

  describe '#notifications_count' do
    let(:current_user) { users(:hanako) }

    it '自分宛ての未読通知のうちブロックしていない相手の分だけを数える' do
      current_user.block_user!(users(:taro))
      users(:taro).follow(current_user)
      users(:jiro).follow(current_user).update!(read: true)
      users(:jiro).follow(posts(:hanako_first))
      users(:saburo).follow(current_user)

      assert_equal 2, notifications_count
    end

    it '未読がなければnilを返す' do
      users(:jiro).follow(current_user).update!(read: true)

      assert_nil notifications_count
    end
  end

  describe '#avatar_image_tag' do
    let(:user) { users(:hanako) }

    %i[small medium original].each do |size|
      it "#{size}を指定すると対応する画像URLを使う" do
        user.update!(avatar_file_name: 'avatar.png', avatar_content_type: 'image/png')

        render html: avatar_image_tag(user, size)

        assert_select 'img[src=?]', user.avatar.url(size)
      end
    end

    it '呼び出し側が指定した属性を優先する' do
      render html: avatar_image_tag(user, :small, width: 42, alt: user.name)

      assert_select 'img[width="42"][alt=?]', user.name
    end
  end
end
