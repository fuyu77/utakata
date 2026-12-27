# frozen_string_literal: true

require 'test_helper'

class BlockedUsersVisibilityTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @viewer = users(:hanako)
    @other = users(:taro)
    @post = posts(:taro_first)
    @viewer.block_user!(@other)
    sign_in @viewer
  end

  describe '短歌と歌人を探す' do
    it 'ブロックした歌人の短歌を人気・新着・検索・フォロー中・いいねした歌から除外する' do
      PopularPost.create!(post: @post, position: 1)
      @viewer.follow(@other)
      @viewer.follow(@post)

      [root_path, posts_path, posts_search_index_path(keyword: '歌'), timeline_index_path, favorites_path].each do |path|
        get path

        assert_response :success
        assert_not_includes response.body, @post.tanka, path
      end

      @viewer.unblock_user!(@other)
      get favorites_path

      assert_includes response.body, @post.tanka
    end

    it '歌人検索ではブロックした歌人を名前で探して解除用の歌人ページに移動できる' do
      get users_search_index_path(keyword: '太')

      assert_response :success
      assert_select 'a[href=?]', user_path(@other), text: @other.name
      assert_not_includes response.body, @post.tanka
    end

    it '空欄検索で開く歌人一覧からもブロックした歌人のページを開ける' do
      get posts_search_index_path(keyword: '')

      assert_redirected_to users_path
      follow_redirect!

      assert_select 'a[href=?]', user_path(@other), text: @other.name
      assert_not_includes response.body, @post.tanka
    end

    it 'フォロー関係・いいねした人から除外する' do
      third = users(:jiro)
      @other.follow(third)
      third.follow(@other)
      @other.follow(posts(:jiro_first))

      [users_user_followers_path(third),
       users_user_followees_path(third), posts_post_followers_path(posts(:jiro_first))].each do |path|
        get path

        assert_response :success
        assert_not_includes response.body, @other.name, path
      end
    end

    it '直接アクセスしても対象の短歌やフォロー関係を表示しない' do
      [post_path(@post), posts_post_followers_path(@post),
       users_user_followees_path(@other), users_user_followers_path(@other)].each do |path|
        sign_in @viewer
        get path

        assert_response :not_found, path
      end
    end

    it '解除すると相互フォローといいねがそのまま一覧に戻る' do
      @viewer.follow(@other)
      @other.follow(@viewer)
      @other.follow(posts(:hanako_first))
      paths = [users_user_followers_path(@viewer), users_user_followees_path(@viewer),
               posts_post_followers_path(posts(:hanako_first))]
      paths.each do |path|
        get path

        assert_not_includes response.body, @other.name
      end

      @viewer.unblock_user!(@other)
      paths.each do |path|
        get path

        assert_includes response.body, @other.name
      end
    end
  end

  describe '件数の表示と操作後の更新' do
    it '短歌一覧・詳細・いいねした人・CSVではブロックした歌人のいいねだけを引く' do
      target = posts(:hanako_first)
      @other.follow(target)
      users(:jiro).follow(target)

      [posts_path, user_path(@viewer), post_path(target), posts_post_followers_path(target)].each do |path|
        get path

        assert_select "#favorites_count_post_#{target.id}", text: '1'
      end

      get exports_path(format: :csv)
      rows = CSV.parse(response.body.delete_prefix("\uFEFF"), headers: true)

      assert_equal '1', rows.find { |row| row['短歌'] == target.tanka }['いいね数']

      @viewer.unblock_user!(@other)
      get post_path(target)

      assert_select '.favorites-count', text: '2'
    end

    it 'マイページの相互フォローといいねの件数は見る人のブロックだけを反映する' do
      @viewer.follow(@other)
      @other.follow(@viewer)
      target = posts(:hanako_first)
      @other.follow(target)

      { @viewer => '0', @other => '1', users(:jiro) => '1', nil => '1' }.each do |viewer, count|
        viewer ? sign_in(viewer) : sign_out(:user)
        get user_path(@viewer)

        assert_select 'a[href=?] span', users_user_followees_path(@viewer), text: count
        assert_select 'a[href=?] span', users_user_followers_path(@viewer), text: count
        assert_select "#favorites_count_post_#{target.id}", text: count
      end
    end

    it '第三者の歌人ページでもブロックした歌人を数えない' do
      third = users(:jiro)
      target = posts(:jiro_first)
      @other.follow(target)
      @other.follow(third)
      third.follow(@other)

      get user_path(third)

      assert_select '.poet-counts a span', text: '0', count: 2
      assert_select '.favorites-count', text: '0'
    end

    it 'いいねとフォローの操作後もブロックした歌人を数えない' do
      third = users(:jiro)
      target = posts(:jiro_first)
      @other.follow(target)
      @other.follow(third)

      post favorites_path(post_id: target.id, size: 'sm'), as: :turbo_stream

      assert_select '.favorites-count', text: '1'

      post relationships_path(user_id: third.id), as: :turbo_stream

      assert_select "#followers_count_user_#{third.id}", text: '1'
    end
  end

  describe 'ブロックした歌人のページを開く' do
    it 'ブロック中も歌人名と自己紹介を表示する' do
      @other.update!(profile: '海のそばで暮らしています。')
      get user_path(@other)

      assert_response :success
      assert_select '.poet-signature h1', text: @other.name
      assert_select '.poet-description p', text: @other.profile
    end

    it 'ブロック中はフォロー関係へのリンクを外して件数を表示する' do
      get user_path(@other)

      assert_select '.poet-counts span', count: 3
      assert_select '.poet-counts div:last-child span', text: '1'
      assert_select '.poet-counts a', count: 0
    end

    it 'ブロック中は歌人ページの短歌とページ送りを隠して理由を表示する' do
      get user_path(@other)

      assert_not_includes response.body, @post.tanka
      assert_select '.pagination', count: 0
      assert_includes response.body, 'この歌人の短歌と通知をブロックしています。'
    end

    it 'ブロック中はフォローとその他メニューの代わりに解除ボタンを表示する' do
      get user_path(@other)
      path = block_path(@other, from: 'profile')

      assert_select '.poet-follow, .poet-more, #block-confirmation', count: 0
      assert_select 'form[action=?][data-turbo-confirm] button', path, text: 'ブロックを解除'
    end

    it '歌人ページから解除すると同じページに戻り短歌とフォロー状態が再表示される' do
      @viewer.follow(@other)
      delete block_path(@other, from: 'profile'), as: :turbo_stream

      assert_redirected_to user_path(@other), status: :see_other
      follow_redirect!

      assert_includes response.body, @post.tanka
      assert_select '.poet-follow[aria-pressed="true"]'
    end
  end

  describe '通知を読む' do
    it 'ブロックした歌人からのいいねを通知や未読件数に含めない' do
      @other.follow(posts(:hanako_first))
      users(:jiro).follow(@viewer)

      get posts_path

      assert_select '#notifications-count', text: '1'
      get notifications_path

      assert_not_includes response.body, @other.name
      assert_includes response.body, users(:jiro).name
    end

    it '通知を開くと表示したフォローだけが既読になり、非表示のいいねは未読のまま残る' do
      hidden = @other.follow(posts(:hanako_first))
      visible = users(:jiro).follow(@viewer)
      get notifications_path

      assert_not hidden.reload.read?
      assert_predicate visible.reload, :read?
    end

    it '解除後に未読件数が戻り、通知を開くといいねが既読になる' do
      hidden = @other.follow(posts(:hanako_first))
      get notifications_path
      @viewer.unblock_user!(@other)
      get posts_path

      assert_select '#notifications-count', text: '1'
      get notifications_path

      assert_includes response.body, @other.name
      assert_predicate hidden.reload, :read?
    end
  end

  describe 'ブロックされた側と第三者からの見え方' do
    it 'ブロックされた側は投稿を読んでいいねでき、ブロックした側の通知には出ない' do
      sign_in @other
      target = posts(:hanako_first)
      get post_path(target)

      assert_response :success
      post favorites_path(post_id: target.id), as: :turbo_stream

      assert @other.following?(target)
      sign_in @viewer
      get notifications_path

      assert_not_includes response.body, @other.name
    end

    it 'ログアウトすると公開されている短歌を読める' do
      sign_out @viewer
      get post_path(@post)

      assert_response :success
      assert_includes response.body, @post.tanka
    end

    it '第三者にはブロックがフォローとして見えない' do
      sign_in users(:jiro)
      get users_user_followers_path(@viewer)

      assert_not_includes response.body, @other.name
      get users_user_followees_path(@other)

      assert_not_includes response.body, @viewer.name
    end

    it '第三者は両者の投稿を読める' do
      sign_in users(:jiro)
      get posts_path

      assert_includes response.body, @post.tanka
      assert_includes response.body, posts(:hanako_first).tanka
    end
  end
end
