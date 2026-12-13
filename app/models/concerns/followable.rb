# frozen_string_literal: true

# acts_as_follower から移植。ライセンスは licenses/acts_as_follower.txt を参照。
module Followable
  extend ActiveSupport::Concern

  included do
    has_many :followings, as: :followable, dependent: :destroy, class_name: 'Follow'
  end

  def followers_count(excluding: [])
    followings.where.not(follower_id: excluding.to_a).count
  end
end
