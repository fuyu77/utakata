# frozen_string_literal: true

require 'test_helper'

describe Follower do
  let(:user) { users(:hanako) }
  let(:other) { users(:taro) }

  describe '#follow' do
    it '歌人をフォローすると相手宛ての未読通知を保存する' do
      follow = user.follow(other).reload

      assert_equal other, follow.followable
      assert_equal other.id, follow.user_id
      assert_not follow.read?
    end

    it '短歌にいいねすると、詠んだ歌人宛てに未読通知を保存する' do
      post = posts(:taro_first)
      like = user.follow(post).reload

      assert_equal post, like.followable
      assert_equal other.id, like.user_id
      assert_not like.read?
    end

    it '自分自身にはフォローを作らずnilを返す' do
      assert_no_difference 'Follow.count' do
        assert_nil user.follow(user)
      end
    end

    it '同じ歌人を再度フォローしても既存のフォローを返す' do
      follow = user.follow(other)

      assert_no_difference 'Follow.count' do
        assert_equal follow, user.follow(other)
      end
    end

    it '同じ短歌に再度いいねしても既存のいいねを返す' do
      post = posts(:taro_first)
      like = user.follow(post)

      assert_no_difference 'Follow.count' do
        assert_equal like, user.follow(post)
      end
    end
  end

  describe '#following?' do
    it '歌人をフォローしても、その歌人の短歌はいいね済みにならない' do
      user.follow(other)

      assert user.following?(other)
      assert_not user.following?(posts(:taro_first))
    end
  end

  describe '#following_by_type' do
    it '種類に応じてフォロー中の歌人またはいいねした短歌を返す' do
      post = posts(:taro_first)
      user.follow(other)
      user.follow(post)

      assert_equal [other], user.following_by_type('User').to_a
      assert_equal [post], user.following_by_type('Post').to_a
    end
  end

  describe '#following_by_type_count' do
    it 'フォロー数に短歌へのいいねは含めない' do
      user.follow(other)
      user.follow(users(:jiro))
      user.follow(posts(:taro_first))

      assert_equal 2, user.following_by_type_count('User')
    end

    it '指定した歌人をフォロー数から除く' do
      user.follow(other)
      user.follow(users(:jiro))

      assert_equal 1, user.following_by_type_count('User', excluding: [other.id])
    end
  end

  describe '#stop_following' do
    it '歌人のフォローを解除してもその歌人の短歌へのいいねは残る' do
      user.follow(other)
      user.follow(posts(:taro_first))

      user.stop_following(other)

      assert_not user.following?(other)
      assert user.following?(posts(:taro_first))
    end

    it 'いいねを取り消しても、その短歌を詠んだ歌人へのフォローは残る' do
      user.follow(other)
      post = posts(:taro_first)
      user.follow(post)

      user.stop_following(post)

      assert user.following?(other)
      assert_not user.following?(post)
    end

    it 'フォローしていない歌人ならnilを返す' do
      assert_nil user.stop_following(other)
    end
  end
end
