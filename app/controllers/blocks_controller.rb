# frozen_string_literal: true

class BlocksController < ApplicationController
  before_action :authenticate_user!

  def index
    @users = User.where(id: current_user.blocked_user_ids).order(:id).page(params[:page])
  end
end
