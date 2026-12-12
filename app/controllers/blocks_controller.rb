# frozen_string_literal: true

class BlocksController < ApplicationController
  before_action :authenticate_user!

  def index
    @users = User.where(id: current_user.blocked_user_ids).order(:id).page(params[:page])
  end

  def create
    user = User.find(params.expect(:user_id))
    return head :unprocessable_content if user == current_user

    BlockMailer.created(current_user.id, user.id).deliver_later if current_user.block_user!(user)
    destination = hotwire_native_app? ? root_path(reset_after_block: 1) : root_path
    redirect_to destination, status: :see_other, notice: '歌人をブロックしました'
  end

  def destroy
    current_user.unblock_user!(User.find(params.expect(:user_id)))
    redirect_to blocks_path, status: :see_other, notice: 'ブロックを解除しました'
  end
end
