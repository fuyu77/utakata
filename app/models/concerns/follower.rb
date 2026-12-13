# frozen_string_literal: true

# acts_as_follower から移植。ライセンスは licenses/acts_as_follower.txt を参照。
module Follower
  extend ActiveSupport::Concern

  included do
    has_many :follows, foreign_key: :follower_id, inverse_of: :follower, dependent: :destroy
  end

  def follow(followable)
    return if self == followable

    # 歌人のフォローと短歌のいいねを同じテーブルに記録し、通知先を保存する。
    recipient_id = followable.is_a?(User) ? followable.id : followable.user_id
    follows.find_or_create_by!(followable: followable, user_id: recipient_id)
  end

  def stop_following(followable)
    follows.find_by(followable: followable)&.destroy
  end

  def following?(followable)
    follows.exists?(followable: followable)
  end

  def following_by_type(followable_type)
    followable_type.constantize.joins(:followings).where(follows: { follower: self })
  end

  def following_by_type_count(followable_type, excluding: [])
    follows.where(followable_type: followable_type).where.not(followable_id: excluding.to_a).count
  end
end
