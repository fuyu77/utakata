# frozen_string_literal: true

class Users::FollowersController < ApplicationController
  def index
    @user = User.visible_to(current_user).find(params.expect(:user_id))
    user_ids = Follow.unblocked.where(followable_type: 'User', followable_id: @user.id)
                     .order(id: :desc)
                     .pluck(:follower_id)
    @users = User.visible_to(current_user).where(id: user_ids).order_by_ids(user_ids).page(params[:page])
  end
end
