# frozen_string_literal: true

require 'test_helper'

describe User do
  describe '歌人のブロック' do
    let(:user) { users(:hanako) }
    let(:other) { users(:taro) }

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

    it '一方のブロック解除で逆方向のブロックは解除されない' do
      user.block_user!(other)
      other.block_user!(user)
      user.unblock_user!(other)

      assert_empty user.blocks
      assert other.blocks.exists?(blocked_user: user)
    end

    it '退会すると両方向のブロックが消える' do
      user.block_user!(other)
      other.block_user!(user)
      user.destroy!

      assert_empty Block.all
    end
  end

  describe 'twitter_idのバリデーション' do
    it '英数字とアンダースコアの値を登録できる' do
      user = users(:hanako)

      user.twitter_id = 'utakata_tanka77'

      assert_predicate user, :valid?
    end

    it '先頭の@を除去して登録する' do
      user = users(:hanako)

      user.twitter_id = '@utakatanka'

      assert user.save
      assert_equal 'utakatanka', user.reload.twitter_id
    end

    it '先頭に@が複数ある値を登録できない' do
      user = users(:hanako)

      user.twitter_id = '@@utakatanka'

      assert_not user.valid?
    end

    it '途中に@がある値を登録できない' do
      user = users(:hanako)

      user.twitter_id = 'utakata@tanka'

      assert_not user.valid?
    end

    it '末尾に@がある値を登録できない' do
      user = users(:hanako)

      user.twitter_id = 'utakatanka@'

      assert_not user.valid?
    end

    it '英数字とアンダースコア以外を含む値を登録できない' do
      user = users(:hanako)

      user.twitter_id = 'utakata-tanka'

      assert_not user.valid?
    end

    it '16文字の値を登録できない' do
      user = users(:hanako)

      user.twitter_id = 'utakata_tanka777'

      assert_not user.valid?
    end
  end

  describe '#update_without_current_password' do
    it '現在のパスワードなしでユーザー情報を更新する' do
      user = users(:hanako)
      params = { name: '更新後の名前', current_password: '誤ったパスワード' }

      assert user.update_without_current_password(params)
      assert_equal '更新後の名前', user.reload.name
      assert_not params.key?(:current_password)
    end
  end

  describe '#today_posts_count' do
    it '当日0時以降に作成した投稿数を返す' do
      user = users(:hanako)

      travel_to Time.zone.local(2026, 8, 15, 12) do
        posts(:hanako_first).update!(created_at: Time.current.beginning_of_day)
        posts(:hanako_second).update!(created_at: Time.current.beginning_of_day - 1.second)

        assert_equal 1, user.today_posts_count
      end
    end
  end
end
