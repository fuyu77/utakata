# frozen_string_literal: true

class Follow < ApplicationRecord
  scope :notifications_for, lambda { |user|
    where(user_id: user.id).where.not(follower_id: user.blocked_user_ids)
  }

  belongs_to :followable, polymorphic: true
  belongs_to :follower, class_name: 'User', inverse_of: :follows
end
