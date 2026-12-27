# frozen_string_literal: true

require 'test_helper'

describe Post do
  describe 'tankaのバリデーション' do
    let(:post) { posts(:hanako_first) }

    it '空欄を許可しない' do
      post.tanka = ' ' * 5

      assert_not post.valid?
      assert post.errors.of_kind?(:tanka, :blank)
    end

    it '4文字は拒否し、5文字から許可する' do
      post.tanka = '歌' * 4

      assert_not post.valid?
      assert post.errors.of_kind?(:tanka, :too_short)

      post.tanka = '歌' * 5

      assert_predicate post, :valid?
    end

    it '1000文字まで許可し、1001文字は拒否する' do
      post.tanka = '歌' * 1000

      assert_predicate post, :valid?

      post.tanka = '歌' * 1001

      assert_not post.valid?
      assert post.errors.of_kind?(:tanka, :too_long)
    end

    it '別の作者の短歌とも本文が重複できない' do
      post.tanka = posts(:taro_first).tanka

      assert_not post.valid?
      assert post.errors.of_kind?(:tanka, :taken)
    end
  end

  describe 'published_atのバリデーション' do
    it '投稿日時を必須とする' do
      post = posts(:hanako_first)
      post.published_at = nil

      assert_not post.valid?
      assert post.errors.of_kind?(:published_at, :blank)
    end
  end

  describe '.visible_to' do
    it '閲覧者がブロックした作者の短歌だけを除く' do
      users(:taro).block_user!(users(:hanako))

      assert_equal posts(:taro_first, :jiro_first).sort_by(&:id), Post.visible_to(users(:taro)).order(:id).to_a
    end

    it '未ログインなら全員の短歌を返す' do
      users(:taro).block_user!(users(:hanako))

      assert_equal 4, Post.visible_to(nil).count
    end
  end

  describe '#input_tanka' do
    it '編集用の短歌記法に変換する' do
      post = posts(:hanako_first)
      post.tanka = '泡<rp>（</rp><rt>うた</rt><rp>）</rp><span class="tate">縦</span>'

      assert_equal '泡<rt>うた</rt><tate>縦</tate>', post.input_tanka
    end
  end

  describe '#tanka_text' do
    it 'HTMLタグを除いた短歌本文を返す' do
      post = posts(:hanako_first)
      post.tanka = '泡<ruby>沫<rt>うたかた</rt></ruby><br>の歌'

      assert_equal '泡沫うたかたの歌', post.tanka_text
    end
  end

  describe '#twitter_share_url' do
    it '短歌本文と作者名を含むX共有URLを返す' do
      post = posts(:hanako_first)
      post.tanka = '泡沫の歌'

      assert_equal(
        'https://x.com/intent/tweet?url=https://example.com/posts/1&text=%E6%B3%A1%E6%B2%AB%E3%81%AE%E6%AD%8C%0a／%E5%B1%B1%E7%94%B0%E8%8A%B1%E5%AD%90%0a',
        post.twitter_share_url('https://example.com/posts/1')
      )
    end
  end

  describe '#likes_count' do
    it '作者へのフォローを含めず短歌のいいね数を返す' do
      post = posts(:hanako_first)
      users(:taro).follow(users(:hanako))
      users(:taro).follow(post)
      users(:jiro).follow(post)

      assert_equal 2, post.likes_count
    end

    it '除外した歌人のいいねは数えない' do
      post = posts(:hanako_first)
      users(:taro).follow(post)
      users(:jiro).follow(post)

      assert_equal 1, post.likes_count(excluding: [users(:taro).id])
    end
  end

  describe '#destroy!' do
    it '削除した短歌へのいいねだけが消え、作者へのフォローと別の短歌へのいいねは残る' do
      user = users(:hanako)
      post = posts(:taro_first)
      follow = user.follow(users(:taro))
      user.follow(post)
      like = user.follow(posts(:jiro_first))

      post.destroy!

      assert_equal [follow, like], user.follows.order(:id).to_a
    end
  end
end
