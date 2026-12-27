# frozen_string_literal: true

require 'test_helper'

describe PopularPost do
  describe '.refresh!' do
    let(:now) { Time.zone.local(2026, 8, 15, 12) }

    it 'いいねの多い順に並べ、同じ作者からは最多の一首だけを選ぶ' do
      first = posts(:hanako_first)
      second = posts(:hanako_second)
      third = posts(:taro_first)
      first.update!(created_at: now - 3.days)
      second.update!(created_at: now - 2.days)
      third.update!(created_at: now - 1.day)

      like(:jiro, first, now)
      like(:jiro, second, now)
      like(:saburo, second, now)
      like(:jiro, third, now)
      like(:saburo, third, now)
      like(:hanako, third, now)

      PopularPost.refresh!(now:)

      assert_equal [third.id, second.id], PopularPost.order(:position).pluck(:post_id)
    end

    it 'ちょうど24時間前のいいねを数え、さらに1秒前のいいねは除く' do
      like(:jiro, posts(:hanako_first), now - 24.hours)
      like(:jiro, posts(:taro_first), now - 24.hours - 1.second)

      PopularPost.refresh!(now:)

      assert_equal [posts(:hanako_first).id], PopularPost.pluck(:post_id)
    end

    it '相手の短歌に7日前にいいねしていたらお返しを除き、7日を1秒過ぎていれば数える' do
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
