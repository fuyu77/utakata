# frozen_string_literal: true

class Follow < ApplicationRecord
  belongs_to :followable, polymorphic: true
  belongs_to :follower, class_name: 'User', inverse_of: :follows
end
