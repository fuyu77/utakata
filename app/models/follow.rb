# frozen_string_literal: true

class Follow < ApplicationRecord
  scope :blocked, -> { where(blocked: true) }
  scope :unblocked, -> { where(blocked: false) }

  belongs_to :followable, polymorphic: true
  belongs_to :follower,   polymorphic: true
end
