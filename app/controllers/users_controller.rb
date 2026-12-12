# frozen_string_literal: true

class UsersController < ApplicationController
  before_action :authenticate_user!, only: %i[index]

  def index
    @users = User.visible_to(current_user).order(id: :desc).page(params[:page])
  end

  def show
    @user = User.visible_to(current_user).find(params.expect(:id))
    @posts = @user.posts.includes(:followings).order(published_at: :desc).page(params[:page])
    @posts_count = @posts.total_count
  end
end
