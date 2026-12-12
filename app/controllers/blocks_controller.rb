# frozen_string_literal: true

class BlocksController < ApplicationController
  before_action :authenticate_user!

  def index
    @users = User.where(id: current_user.blocked_user_ids).order(:id).page(params[:page])
  end

  def create
    @user = User.find(params.expect(:user_id))
    current_user.block_user!(@user)

    respond_to do |format|
      format.turbo_stream { flash.now[:notice] = 'ブロックしました' }
      format.html { redirect_to user_path(@user), status: :see_other, notice: 'ブロックしました' }
    end
  end

  def destroy
    user = User.find(params.expect(:user_id))
    current_user.unblock_user!(user)
    destination = params[:from] == 'profile' ? user_path(user) : blocks_path
    redirect_to destination, status: :see_other, notice: 'ブロックを解除しました'
  end
end
