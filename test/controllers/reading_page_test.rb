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
      assert_select ".reading-page .poem-likes #like_post_#{post.id} a[data-turbo-method] svg[width='16']"
      assert_select '.reading-page a[href=?] img.poem-avatar', user_path(post.user)
    end
  end

  test 'アプリでは戻るバーがある読書画面だけ上余白を詰める' do
    sign_in users(:hanako)
    headers = { 'User-Agent' => 'Utakata Hotwire Native iOS; Turbo Native iOS;' }

    [posts_popular_index_path, posts_path].each do |path|
      get path, headers: headers

      assert_select '.reading-with-back', count: 0
    end

    [timeline_index_path, post_path(posts(:taro_first)), user_path(users(:taro))].each do |path|
      get path, headers: headers

      assert_select '.reading-with-back', count: 1
    end
  end

  test '紙面のいいねと取り消しでハートの塗りと操作が切り替わる' do
    song = posts(:taro_first)
    sign_in users(:hanako)

    post favorites_path(post_id: song.id, size: 'reading'), as: :turbo_stream

    assert_select 'turbo-stream template a[data-turbo-method="delete"] svg[fill="currentColor"]'

    delete favorite_path(song.id, size: 'reading'), as: :turbo_stream

    assert_select 'turbo-stream template a[data-turbo-method="post"] svg[fill="none"]'
    assert_select '.favorites-count a', count: 0
  end

  test 'Web版では従来の一覧を表示する' do
    PopularPost.create!(post: posts(:taro_first), position: 1)
    sign_in users(:hanako)

    [posts_popular_index_path, posts_path, timeline_index_path].each do |path|
      get path

      assert_select '.vertical.tanka-index'
      assert_select '.reading-page', count: 0
      assert_select '.poem-likes .bi'
    end
  end
end
