# frozen_string_literal: true

require 'test_helper'

describe PostsController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '投稿一覧を表示する' do
      get posts_path

      assert_response :success
      assert_includes response.body, posts(:hanako_first).tanka
    end

    it 'ブロックした歌人の短歌を表示せず、その歌人のいいねを短歌のいいね数に含めない' do
      viewer = users(:hanako)
      viewer.block_user!(users(:taro))
      target = posts(:jiro_first)
      users(:taro).follow(target)
      users(:saburo).follow(target)
      sign_in viewer

      get posts_path

      assert_not_includes response.body, posts(:taro_first).tanka
      assert_select "#favorites_count_post_#{target.id}", text: '1'
    end
  end

  describe '#show' do
    it '投稿を表示する' do
      get post_path(posts(:hanako_first))

      assert_response :success
      assert_includes response.body, posts(:hanako_first).tanka
      assert_includes response.body, users(:hanako).name
    end

    it 'ブロックした作者の短歌に直接アクセスすると404を返す' do
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get post_path(posts(:taro_first))

      assert_response :not_found
    end

    it 'ブロックされた側は短歌を読める' do
      users(:hanako).block_user!(users(:taro))
      sign_in users(:taro)

      get post_path(posts(:hanako_first))

      assert_includes response.body, posts(:hanako_first).tanka
    end

    it 'ブロックを解除すると短歌のいいね数に相手の分が戻る' do
      viewer = users(:hanako)
      target = posts(:jiro_first)
      users(:taro).follow(target)
      viewer.block_user!(users(:taro))
      sign_in viewer

      get post_path(target)

      assert_select "#favorites_count_post_#{target.id}", text: '0'

      viewer.unblock_user!(users(:taro))
      get post_path(target)

      assert_select "#favorites_count_post_#{target.id}", text: '1'
    end
  end

  describe '#new' do
    it '未ログインの場合はログイン画面へ遷移する' do
      get new_post_path

      assert_redirected_to new_user_session_path
    end

    it '新規投稿画面を表示する' do
      sign_in users(:hanako)

      get new_post_path

      assert_response :success
      assert_select 'form[action=?] textarea[name="post[tanka]"]', posts_path
    end
  end

  describe '#edit' do
    it '自分の投稿の編集画面を表示する' do
      sign_in users(:hanako)

      get edit_post_path(posts(:hanako_first))

      assert_response :success
      assert_select 'textarea[name="post[tanka]"]', text: '春の歌です'
    end

    it '他ユーザーの投稿の場合はトップページへ遷移する' do
      sign_in users(:hanako)

      get edit_post_path(posts(:taro_first))

      assert_redirected_to root_path
    end

    it '未ログインならログイン画面に移動する' do
      get edit_post_path(posts(:hanako_first))

      assert_redirected_to new_user_session_path
    end
  end

  describe '#create' do
    it '装飾記法を変換して投稿する' do
      user = users(:hanako)
      sign_in user

      assert_difference 'user.posts.count', 1 do
        post posts_path, params: { post: { tanka: '泡<rt>うた</rt><tate>縦書き</tate>' } }
      end

      assert_redirected_to posts_path
      assert_equal '泡<rp>（</rp><rt>うた</rt><rp>）</rp><span class="tate">縦書き</span>', user.posts.last.tanka
    end

    it '本文が空の場合はエラーを表示する' do
      sign_in users(:hanako)

      assert_no_difference 'Post.count' do
        post posts_path, params: { post: { tanka: '' } }, as: :turbo_stream
      end

      assert_response :success
      assert_select 'turbo-stream[action="replace"][target="toast"]'
      assert_select '[role="alert"]', text: /短歌/
    end

    it '当日の10首目までは保存し、11首目は保存せずに知らせる' do
      freeze_time
      user = users(:saburo)
      sign_in user
      9.times { |i| user.posts.create!(tanka: "今日の歌その#{i}", published_at: Time.current) }

      post posts_path, params: { post: { tanka: '今日の十首目' } }

      assert_redirected_to posts_path

      post posts_path, params: { post: { tanka: '今日の十一首目' } }, as: :turbo_stream

      assert_select 'turbo-stream[target="toast"] [role="alert"]', text: /10/
      assert_equal 10, user.posts.count
    end
  end

  describe '#update' do
    it '投稿を更新する' do
      post_record = posts(:hanako_first)
      sign_in users(:hanako)

      patch post_path(post_record), params: { post: { tanka: '更新後の短歌です' } }

      assert_redirected_to post_path(post_record)
      assert_equal '更新後の短歌です', post_record.reload.tanka
    end

    it '本文が空の場合はトーストを置き換える' do
      post_record = posts(:hanako_first)
      sign_in users(:hanako)

      patch post_path(post_record), params: { post: { tanka: '' } }, as: :turbo_stream

      assert_response :success
      assert_select 'turbo-stream[action="replace"][target="toast"] [role="alert"]', text: /短歌/
      assert_equal '春の歌です', post_record.reload.tanka
    end

    it '他の歌人の短歌は更新できない' do
      sign_in users(:hanako)
      target = posts(:taro_first)

      patch post_path(target), params: { post: { tanka: '変更後の短歌' } }

      assert_response :not_found
      assert_equal '秋の歌です', target.reload.tanka
    end
  end

  describe '#destroy' do
    it '投稿を削除する' do
      sign_in users(:hanako)

      assert_difference 'Post.count', -1 do
        delete post_path(posts(:hanako_first))
      end

      assert_redirected_to user_path(users(:hanako)), status: :see_other
    end

    it '他の歌人の短歌は削除できない' do
      sign_in users(:hanako)

      assert_no_difference 'Post.count' do
        delete post_path(posts(:taro_first))
      end
      assert_response :not_found
    end
  end
end
