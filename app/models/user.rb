# frozen_string_literal: true

class User < ApplicationRecord
  include Followable
  include Follower
  include SqlQueries

  scope :visible_to, ->(viewer) { where.not(id: viewer.blocked_user_ids) if viewer }

  devise :database_authenticatable,
         :registerable,
         :recoverable,
         :rememberable,
         :trackable,
         :validatable,
         :confirmable

  normalizes :twitter_id, with: ->(twitter_id) { twitter_id.delete_prefix('@') }

  has_many :blocks, foreign_key: :blocker_user_id, inverse_of: :blocker_user, dependent: :delete_all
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

  def block_user!(user)
    return if self == user

    block = blocks.find_or_create_by!(blocked_user: user)
    block if block.previously_new_record?
  end

  def unblock_user!(user)
    block = blocks.find_by(blocked_user: user)
    blocks.destroy(block) if block
  end

  def blocked_user_ids
    blocks.select(:blocked_user_id)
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
