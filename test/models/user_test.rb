# frozen_string_literal: true

require 'test_helper'

describe User do
  let(:user) { users(:hanako) }
  let(:other) { users(:taro) }

  describe '#follow' do
    it '歌人をフォローすると相手宛ての未読通知を保存する' do
      follow = user.follow(other).reload

      assert_equal other, follow.followable
      assert_equal other.id, follow.user_id
      assert_not follow.read?
    end

    it '短歌にいいねすると作者宛ての未読通知を保存する' do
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
    it '作者をフォローしても短歌はいいね済みにならない' do
      user.follow(other)

      assert user.following?(other)
      assert_not user.following?(posts(:taro_first))
    end
  end

  describe '#following_by_type' do
    it '歌人と短歌を指定した種類ごとに返す' do
      post = posts(:taro_first)
      user.follow(other)
      user.follow(post)

      assert_equal [other], user.following_by_type('User').to_a
      assert_equal [post], user.following_by_type('Post').to_a
    end
  end

  describe '#following_by_type_count' do
    it '歌人の件数にはいいねを含めず、除外対象を指定するとその歌人を引く' do
      user.follow(other)
      user.follow(users(:jiro))
      user.follow(posts(:taro_first))

      assert_equal 2, user.following_by_type_count('User')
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

    it 'フォローしていない歌人ならnilを返す' do
      assert_nil user.stop_following(other)
    end
  end

  describe '#block_user!' do
    it '未フォローでもブロックでき、同じ相手への重複操作は無視する' do
      user.block_user!(other)

      assert_no_difference 'Block.count' do
        user.block_user!(other)
      end

      assert_equal [other.id], user.blocks.pluck(:blocked_user_id)
      assert_equal 0, user.followers_count
    end

    it '自分自身のブロックはDBのCHECK制約で拒否する' do
      error = assert_raises(ActiveRecord::StatementInvalid) { user.block_user!(user) }

      assert_instance_of PG::CheckViolation, error.cause
    end
  end

  describe 'ブロックから解除まで' do
    it 'ブロック中も解除後も相互フォローと双方のいいねを変更しない' do
      user.follow(other)
      other.follow(user)
      user.follow(posts(:taro_first))
      other.follow(posts(:hanako_first))
      before = Follow.order(:id).map(&:attributes)

      user.block_user!(other)

      assert_equal before, Follow.order(:id).map(&:attributes)
      user.unblock_user!(other)

      assert_equal before, Follow.order(:id).map(&:attributes)
    end
  end

  describe '#unblock_user!' do
    it '一方のブロック解除で逆方向のブロックは解除されない' do
      user.block_user!(other)
      other.block_user!(user)
      user.unblock_user!(other)

      assert_empty user.blocks
      assert other.blocks.exists?(blocked_user: user)
    end
  end

  describe '#destroy!' do
    it '退会者が行ったフォローといいね、受けたフォローと投稿へのいいねだけを削除する' do
      user.follow(other)
      other.follow(user)
      user.follow(posts(:taro_first))
      other.follow(posts(:hanako_first))
      unrelated = users(:jiro).follow(other)

      user.destroy!

      assert_equal [unrelated], Follow.all.to_a
    end

    it '退会すると両方向のブロックが消える' do
      user.block_user!(other)
      other.block_user!(user)
      user.destroy!

      assert_empty Block.all
    end
  end

  describe 'twitter_idのバリデーション' do
    it '英数字とアンダースコアを含む15文字の値は有効' do
      user.twitter_id = 'utakata_tanka77'

      assert_predicate user, :valid?
    end

    it '先頭の@を除去して登録する' do
      user.twitter_id = '@utakatanka'

      assert user.save
      assert_equal 'utakatanka', user.reload.twitter_id
    end

    it '先頭に@が複数ある値を登録できない' do
      user.twitter_id = '@@utakatanka'

      assert_not user.valid?
      assert user.errors.of_kind?(:twitter_id, :invalid)
    end

    it '途中に@がある値を登録できない' do
      user.twitter_id = 'utakata@tanka'

      assert_not user.valid?
      assert user.errors.of_kind?(:twitter_id, :invalid)
    end

    it '末尾に@がある値を登録できない' do
      user.twitter_id = 'utakatanka@'

      assert_not user.valid?
      assert user.errors.of_kind?(:twitter_id, :invalid)
    end

    it '英数字とアンダースコア以外を含む値を登録できない' do
      user.twitter_id = 'utakata-tanka'

      assert_not user.valid?
      assert user.errors.of_kind?(:twitter_id, :invalid)
    end

    it '16文字の値を登録できない' do
      user.twitter_id = 'utakata_tanka777'

      assert_not user.valid?
      assert user.errors.of_kind?(:twitter_id, :too_long)
    end
  end

  describe '#update_without_current_password' do
    it '現在のパスワードなしでユーザー情報を更新する' do
      params = { name: '更新後の名前', current_password: '誤ったパスワード' }

      assert user.update_without_current_password(params)
      assert_equal '更新後の名前', user.reload.name
      assert_not params.key?(:current_password)
    end
  end

  describe '#today_posts_count' do
    it '当日0時以降に作成した投稿数を返す' do
      travel_to Time.zone.local(2026, 8, 15, 12) do
        posts(:hanako_first).update!(created_at: Time.zone.local(2026, 8, 15, 0))
        posts(:hanako_second).update!(created_at: Time.zone.local(2026, 8, 14, 23, 59, 59))

        assert_equal 1, user.today_posts_count
      end
    end
  end
end
