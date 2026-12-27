# frozen_string_literal: true

require 'test_helper'

describe User do
  let(:user) { users(:hanako) }
  let(:other) { users(:taro) }

  describe 'nameのバリデーション' do
    it '空欄を許可しない' do
      user.name = ' '

      assert_not user.valid?
      assert user.errors.of_kind?(:name, :blank)
    end

    it '50文字まで許可し、51文字は拒否する' do
      user.name = '歌' * 50

      assert_predicate user, :valid?

      user.name = '歌' * 51

      assert_not user.valid?
      assert user.errors.of_kind?(:name, :too_long)
    end
  end

  describe 'profileのバリデーション' do
    it '1000文字まで許可し、1001文字は拒否する' do
      user.profile = '歌' * 1000

      assert_predicate user, :valid?

      user.profile = '歌' * 1001

      assert_not user.valid?
      assert user.errors.of_kind?(:profile, :too_long)
    end
  end

  describe 'avatarのバリデーション' do
    it '画像を許可し、PDFを拒否する' do
      user.avatar_file_name = 'avatar.png'
      user.avatar_content_type = 'image/png'

      assert_predicate user, :valid?

      user.avatar_file_name = 'avatar.pdf'
      user.avatar_content_type = 'application/pdf'

      assert_not user.valid?
      assert_not_empty user.errors[:avatar_content_type]
    end
  end

  describe 'twitter_idのバリデーション' do
    it '空欄を許可する' do
      user.twitter_id = ''

      assert_predicate user, :valid?
    end

    it '英数字とアンダースコアを含む15文字のXアカウントを登録できる' do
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

    it '16文字のXアカウントは登録できない' do
      user.twitter_id = 'utakata_tanka777'

      assert_not user.valid?
      assert user.errors.of_kind?(:twitter_id, :too_long)
    end
  end

  describe '.visible_to' do
    it '閲覧者がブロックした歌人だけを除く' do
      user.block_user!(other)
      users(:jiro).block_user!(user)

      assert_equal users(:hanako, :jiro, :saburo).sort_by(&:id), User.visible_to(user).order(:id).to_a
    end

    it '未ログインなら全員を返す' do
      user.block_user!(other)

      assert_equal 4, User.visible_to(nil).count
    end
  end

  describe '#block_user!' do
    it 'フォローしていない歌人をブロックしてもフォロー関係は生まれない' do
      user.block_user!(other)

      assert_equal [other.id], user.blocks.pluck(:blocked_user_id)
      assert_empty Follow.all
    end

    it '同じ歌人を再びブロックしてもブロックは重複しない' do
      user.block_user!(other)

      assert_no_difference 'Block.count' do
        user.block_user!(other)
      end
    end

    it '自分自身のブロックはDBのCHECK制約で拒否する' do
      error = assert_raises(ActiveRecord::StatementInvalid) { user.block_user!(user) }

      assert_instance_of PG::CheckViolation, error.cause
    end

    it 'ブロックしても相互フォローと双方のいいねを変更しない' do
      user.follow(other)
      other.follow(user)
      user.follow(posts(:taro_first))
      other.follow(posts(:hanako_first))
      before = Follow.order(:id).to_a

      user.block_user!(other)

      assert_equal before, Follow.order(:id).to_a
    end
  end

  describe '#unblock_user!' do
    it '解除してもフォローといいねは残る' do
      follow = user.follow(other)
      like = other.follow(posts(:hanako_first))
      user.block_user!(other)

      user.unblock_user!(other)

      assert_equal [follow, like], Follow.order(:id).to_a
    end

    it 'お互いをブロックしているとき、自分が解除しても相手のブロックは残る' do
      user.block_user!(other)
      other.block_user!(user)
      user.unblock_user!(other)

      assert_empty user.blocks
      assert other.blocks.exists?(blocked_user: user)
    end
  end

  describe '#blocked_user_ids' do
    it '自分がブロックした相手のIDだけを返す' do
      user.block_user!(other)
      users(:jiro).block_user!(user)

      assert_equal [other.id], user.blocked_user_ids.map(&:blocked_user_id)
    end
  end

  describe '#destroy!' do
    it '退会すると自分のフォローとフォロワーが消え、他の歌人同士のフォローは残る' do
      user.follow(other)
      other.follow(user)
      unrelated = users(:jiro).follow(other)

      user.destroy!

      assert_equal [unrelated], Follow.all.to_a
    end

    it '退会すると自分が付けたいいねと自分の短歌に付いたいいねが消える' do
      user.follow(posts(:taro_first))
      other.follow(posts(:hanako_first))
      unrelated = users(:jiro).follow(posts(:taro_first))

      user.destroy!

      assert_equal [unrelated], Follow.all.to_a
    end

    it '退会すると自分から相手へのブロックも、相手から自分へのブロックも消える' do
      user.block_user!(other)
      other.block_user!(user)
      user.destroy!

      assert_empty Block.all
    end
  end

  describe '#update_without_current_password' do
    it '現在のパスワードが間違っていても歌人名を変更できる' do
      params = { name: 'みずの花子', current_password: '誤ったパスワード' }

      assert user.update_without_current_password(params)
      assert_equal 'みずの花子', user.reload.name
    end

    it '歌人名を空にすると更新に失敗し、元の名前が残る' do
      original_name = user.name

      assert_not user.update_without_current_password({ name: '' })
      assert_equal original_name, user.reload.name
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
