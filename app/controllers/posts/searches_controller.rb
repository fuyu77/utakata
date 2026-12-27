# frozen_string_literal: true

class Posts::SearchesController < ApplicationController
  before_action :authenticate_user!

  def show
    redirect_to users_path if params[:keyword].blank?

    @keyword = params[:keyword]
    @posts = Post.visible_to(current_user).includes(:user, :followings)
                 .like('tanka', @keyword).order(id: :desc).page(params[:page])
  end
end
