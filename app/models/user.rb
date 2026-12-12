# frozen_string_literal: true

class User < ApplicationRecord
  include SqlQueries

  scope :visible_to, ->(viewer) { where.not(id: viewer.blocked_user_ids) if viewer }

  acts_as_followable
  acts_as_follower

  devise :database_authenticatable,
         :registerable,
         :recoverable,
         :rememberable,
         :trackable,
         :validatable,
         :confirmable

  normalizes :twitter_id, with: ->(twitter_id) { twitter_id.delete_prefix('@') }

  has_many :posts, dependent: :destroy
  has_attached_file :avatar,
                    styles: { original: '225x225#', medium: '105x105#', small: '60x60#' },
                    convert_options: { all: '-strip' },
                    default_url: 'https://utakata.s3.amazonaws.com/:style/utakata.png'

  validates_attachment_content_type :avatar, content_type: %r{\Aimage/.*\z}
  validates :name, presence: true, length: { maximum: 50 }
  validates :profile, length: { maximum: 1000 }
  validates :twitter_id,
            length: { maximum: 15 },
            format: { with: /\A[0-9A-Za-z_]+\z/, allow_blank: true }

  # ブロックは相手から自分へのフォローと同じ行に記録する。
  def block_user!(user)
    return false if self == user

    with_lock do
      relationship = followings.find_or_initialize_by(follower: user)
      next false if relationship.blocked?

      relationship.update!(user_id: id, blocked: true, read: true)
    end
  end

  def unblock_user!(user)
    followings.blocked.find_by(follower: user)&.destroy!
  end

  def blocked_user_ids
    followings.blocked.where(follower_type: 'User').select(:follower_id)
  end

  def update_without_current_password(params, *)
    params.delete(:current_password)

    result = update(params, *)
    clean_up_passwords
    result
  end

  def today_posts_count
    posts.where(created_at: Time.zone.now.midnight..).count
  end
end
