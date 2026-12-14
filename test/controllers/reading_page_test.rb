# frozen_string_literal: true

require 'test_helper'

class ReadingPageTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test 'アプリの注目・新着・フォロー中で同じ紙面と各リンクを表示する' do
    post = posts(:taro_first)
    PopularPost.create!(post: post, position: 1)
    users(:hanako).follow(post.user)
    sign_in users(:hanako)

    [posts_popular_index_path, posts_path, timeline_index_path].each do |path|
      get path, headers: { 'User-Agent' => 'Utakata Hotwire Native iOS; Turbo Native iOS;' }

      assert_select '.reading-page .poem-text a[href=?]', post_path(post), text: post.tanka
      assert_select ".reading-page .poem-likes #like_post_#{post.id} a[data-turbo-method]"
      assert_select '.reading-page a[href=?] img', user_path(post.user)
    end
  end

  test 'Web版では従来の一覧を表示する' do
    sign_in users(:hanako)

    [posts_popular_index_path, posts_path, timeline_index_path].each do |path|
      get path

      assert_select '.vertical.tanka-index'
      assert_select '.reading-page', count: 0
    end
  end
end
