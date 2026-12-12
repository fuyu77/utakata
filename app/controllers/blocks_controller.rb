# frozen_string_literal: true

class BlocksController < ApplicationController
  before_action :authenticate_user!

  def index
    @users = User.where(id: current_user.blocked_user_ids).order(:id).page(params[:page])
  end

  def create
    user = User.find(params.expect(:user_id))

    BlockMailer.created(current_user.id, user.id).deliver_later if current_user.block_user!(user)
    destination = hotwire_native_app? ? root_path(reset_after_block: 1) : root_path
    redirect_to destination, status: :see_other, notice: 'ブロックしました'
  end

  def destroy
    user = User.find(params.expect(:user_id))
    current_user.unblock_user!(user)
    destination = params[:from] == 'profile' ? user_path(user) : blocks_path
    redirect_to destination, status: :see_other, notice: 'ブロックを解除しました'
  end
end
