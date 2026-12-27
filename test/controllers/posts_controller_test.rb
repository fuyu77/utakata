# frozen_string_literal: true

require 'test_helper'

describe PostsController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '「新しい歌」に短歌を表示する' do
      get posts_path

      assert_response :success
      assert_includes response.body, posts(:hanako_first).tanka
    end

    it '「新しい歌」にはブロックした歌人の短歌を表示しない' do
      viewer = users(:hanako)
      viewer.block_user!(users(:taro))
      sign_in viewer

      get posts_path

      assert_includes response.body, posts(:jiro_first).tanka
      assert_not_includes response.body, posts(:taro_first).tanka
    end

    it '「新しい歌」のいいね数にはブロックした歌人のいいねを含めない' do
      viewer = users(:hanako)
      viewer.block_user!(users(:taro))
      target = posts(:jiro_first)
      users(:taro).follow(target)
      users(:saburo).follow(target)
      sign_in viewer

      get posts_path

      assert_select "#favorites_count_post_#{target.id}", text: '1'
    end
  end

  describe '#show' do
    it '短歌の詳細に本文と歌人名を表示する' do
      get post_path(posts(:hanako_first))

      assert_response :success
      assert_includes response.body, posts(:hanako_first).tanka
      assert_includes response.body, users(:hanako).name
    end

    it 'ブロックした歌人の短歌に直接アクセスすると404を返す' do
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get post_path(posts(:taro_first))

      assert_response :not_found
    end

    it '自分をブロックした歌人の短歌は引き続き読める' do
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
    it '未ログインならログイン画面に移動する' do
      get new_post_path

      assert_redirected_to new_user_session_path
    end

    it '短歌投稿画面に本文の入力欄を表示する' do
      sign_in users(:hanako)

      get new_post_path

      assert_response :success
      assert_select 'form[action=?] textarea[name="post[tanka]"]', posts_path
    end
  end

  describe '#edit' do
    it '自分の短歌を編集するときは入力欄に元の本文を表示する' do
      sign_in users(:hanako)

      get edit_post_path(posts(:hanako_first))

      assert_response :success
      assert_select 'textarea[name="post[tanka]"]', text: posts(:hanako_first).tanka
    end

    it '他の歌人の短歌を編集しようとするとトップページに戻る' do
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
    it 'ルビと縦中横を表示用のHTMLに変換して保存し、「新しい歌」に戻る' do
      user = users(:hanako)
      sign_in user

      tanka = '<tate>12</tate>時のチャイムが鳴れば<ruby>屋上<rt>おくじょう</rt></ruby>に海を見に行く昼休みです'

      assert_difference 'user.posts.count', 1 do
        post posts_path, params: { post: { tanka: } }
      end

      assert_redirected_to posts_path
      expected = '<span class="tate">12</span>時のチャイムが鳴れば' \
                 '<ruby>屋上<rp>（</rp><rt>おくじょう</rt><rp>）</rp></ruby>に海を見に行く昼休みです'

      assert_equal expected, user.posts.last.tanka
    end

    it '本文が空なら短歌を投稿せずエラーを表示する' do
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
      1.upto(9) do |i|
        user.posts.create!(tanka: "あと#{i}駅窓に映った自分にも言い聞かせてるただいまの声", published_at: Time.current)
      end

      post posts_path, params: { post: { tanka: '窓を開け海の匂いを部屋に入れ昨日のままの地図をたたんだ' } }

      assert_redirected_to posts_path

      post posts_path, params: { post: { tanka: '雨あがり傘を忘れたことさえも今日は小さな旅のはじまり' } }, as: :turbo_stream

      assert_select 'turbo-stream[target="toast"] [role="alert"]', text: /10/
      assert_equal 10, user.posts.count
    end
  end

  describe '#update' do
    it '自分の短歌の本文を更新して短歌の詳細に戻る' do
      post_record = posts(:hanako_first)
      sign_in users(:hanako)

      revised = '春の駅改札越しに手を振れば母の手袋だけが明るい'
      patch post_path(post_record), params: { post: { tanka: revised } }

      assert_redirected_to post_path(post_record)
      assert_equal revised, post_record.reload.tanka
    end

    it '本文を空にするとエラーを表示し、元の短歌を残す' do
      post_record = posts(:hanako_first)
      sign_in users(:hanako)

      original = post_record.tanka
      patch post_path(post_record), params: { post: { tanka: '' } }, as: :turbo_stream

      assert_response :success
      assert_select 'turbo-stream[action="replace"][target="toast"] [role="alert"]', text: /短歌/
      assert_equal original, post_record.reload.tanka
    end

    it '他の歌人の短歌は更新できない' do
      sign_in users(:hanako)
      target = posts(:taro_first)

      original = target.tanka
      patch post_path(target), params: { post: { tanka: '秋の駅読みかけの本閉じるたび海の匂いが近づいてくる' } }

      assert_response :not_found
      assert_equal original, target.reload.tanka
    end
  end

  describe '#destroy' do
    it '自分の短歌を削除してマイページに戻る' do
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
