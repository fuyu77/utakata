# frozen_string_literal: true

class Follow < ApplicationRecord
  self.ignored_columns += %w[blocked follower_type]

  belongs_to :followable, polymorphic: true
  belongs_to :follower, class_name: 'User', inverse_of: :follows
end
