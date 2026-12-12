# frozen_string_literal: true

class RelationshipsController < ApplicationController
  before_action :authenticate_user!

  def create
    @user = User.visible_to(current_user).find(params.expect(:user_id))
    return if current_user.following?(@user)

    return head :forbidden if current_user.follow(@user)&.blocked?

    flash.now[:notice] = 'フォローしました'
    respond_to { |format| format.turbo_stream }
  end

  def destroy
    @user = User.visible_to(current_user).find(params.expect(:user_id))
    current_user.stop_following(@user)
    flash.now[:notice] = 'フォローを外しました'
    respond_to { |format| format.turbo_stream }
  end
end
