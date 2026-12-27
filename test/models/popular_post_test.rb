# frozen_string_literal: true

require 'test_helper'

describe PopularPost do
  describe 'postのバリデーション' do
    it '同じ短歌を複数の順位に登録できない' do
      post = posts(:hanako_first)
      PopularPost.create!(post:, position: 1)
      duplicate = PopularPost.new(post:, position: 2)

      assert_not duplicate.valid?
      assert duplicate.errors.of_kind?(:post, :taken)
    end
  end

  describe 'positionのバリデーション' do
    it '1以上の整数を許可する' do
      assert_predicate PopularPost.new(post: posts(:hanako_first), position: 1), :valid?
    end

    [nil, 0, 1.5].each do |position|
      it "順位に#{position.inspect}を指定できない" do
        entry = PopularPost.new(post: posts(:hanako_first), position:)

        assert_not entry.valid?
        assert_not_empty entry.errors[:position]
      end
    end

    it '異なる短歌でも同じ順位には登録できない' do
      PopularPost.create!(post: posts(:hanako_first), position: 1)
      duplicate = PopularPost.new(post: posts(:taro_first), position: 1)

      assert_not duplicate.valid?
      assert duplicate.errors.of_kind?(:position, :taken)
    end
  end

  describe '.refresh!' do
    let(:now) { Time.zone.local(2026, 8, 15, 12) }

    it '「注目の歌」はいいね数の多い順に並べる' do
      spring = posts(:hanako_first)
      autumn = posts(:taro_first)
      like(:jiro, spring, now)
      like(:jiro, autumn, now)
      like(:saburo, autumn, now)

      PopularPost.refresh!(now:)

      assert_equal [autumn.id, spring.id], PopularPost.order(:position).pluck(:post_id)
    end

    it '同じ歌人の短歌が複数あるときは、いいね数が最も多い一首だけを選ぶ' do
      spring = posts(:hanako_first)
      summer = posts(:hanako_second)
      like(:jiro, spring, now)
      like(:jiro, summer, now)
      like(:saburo, summer, now)

      PopularPost.refresh!(now:)

      assert_equal [summer.id], PopularPost.pluck(:post_id)
    end

    it 'いいね数が同じなら先に投稿された短歌を優先する' do
      older = posts(:hanako_first)
      newer = posts(:taro_first)
      older.update!(created_at: now - 2.days)
      newer.update!(created_at: now - 1.day)
      like(:jiro, newer, now)
      like(:jiro, older, now)

      PopularPost.refresh!(now:)

      assert_equal [older.id, newer.id], PopularPost.order(:position).pluck(:post_id)
    end

    it 'ちょうど24時間前のいいねを数え、さらに1秒前のいいねは除く' do
      like(:jiro, posts(:hanako_first), now - 24.hours)
      like(:jiro, posts(:taro_first), now - 24.hours - 1.second)

      PopularPost.refresh!(now:)

      assert_equal [posts(:hanako_first).id], PopularPost.pluck(:post_id)
    end

    it '過去7日以内にいいねを送り合った歌人からのいいねは集計しない' do
      like(:hanako, posts(:taro_first), now - 7.days)
      like(:jiro, posts(:taro_first), now - 7.days - 1.second)
      like(:taro, posts(:hanako_first), now - 1.hour)
      like(:taro, posts(:jiro_first), now - 1.hour)

      PopularPost.refresh!(now:)

      assert_equal [posts(:jiro_first).id], PopularPost.pluck(:post_id)
    end

    it '集計対象がなければ既存の順位を空にする' do
      PopularPost.create!(post: posts(:taro_first), position: 1)

      PopularPost.refresh!(now:)

      assert_empty PopularPost.all
    end

    it '既存の順位を新しい集計結果に置き換える' do
      old_post = posts(:hanako_first)
      new_post = posts(:taro_first)
      PopularPost.create!(post: old_post, position: 1)
      like(:jiro, new_post, now - 1.hour)

      PopularPost.refresh!(now:)

      assert_equal [[new_post.id, 1]], PopularPost.pluck(:post_id, :position)
    end
  end

  private

  def like(follower, post, created_at)
    Follow.create!(follower: users(follower), followable: post, user_id: post.user_id, created_at:)
  end
end
