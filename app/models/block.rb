# frozen_string_literal: true

class Block < ApplicationRecord
  belongs_to :blocker_user, class_name: 'User', inverse_of: :blocks
  belongs_to :blocked_user, class_name: 'User'
end
