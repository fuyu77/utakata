# frozen_string_literal: true

class Follow < ApplicationRecord
  scope :blocked, -> { where(blocked: true) }
  scope :unblocked, -> { where(blocked: false) }

  scope :notifications_for, lambda { |user|
    unblocked.where(user_id: user.id).where.not(follower_id: user.blocked_user_ids)
  }

  belongs_to :followable, polymorphic: true
  belongs_to :follower,   polymorphic: true
end
