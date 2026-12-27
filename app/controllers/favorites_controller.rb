# frozen_string_literal: true

class FavoritesController < ApplicationController
  before_action :authenticate_user!

  def index
    post_ids = Follow.where(followable_type: 'Post', follower_id: current_user.id)
                     .order(id: :desc)
                     .pluck(:followable_id)
    @posts = Post.visible_to(current_user).includes(:user, :followings)
                 .where(id: post_ids).order_by_ids(post_ids).page(params[:page])
  end
end
