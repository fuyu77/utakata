# frozen_string_literal: true

# acts_as_follower から移植。ライセンスは licenses/acts_as_follower.txt を参照。
module Followable
  extend ActiveSupport::Concern

  included do
    has_many :followings, as: :followable, dependent: :destroy, class_name: 'Follow'
  end

  def followers_count
    followings.unblocked.count
  end
end
