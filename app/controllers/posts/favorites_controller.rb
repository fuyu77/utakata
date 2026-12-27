# frozen_string_literal: true

class Posts::FavoritesController < ApplicationController
  before_action :authenticate_user!

  def create
    @post = Post.visible_to(current_user).find(params.expect(:post_id))
    return if current_user.following?(@post)

    current_user.follow(@post)
    respond_to { |format| format.turbo_stream }
  end

  def destroy
    @post = Post.visible_to(current_user).find(params.expect(:post_id))
    current_user.stop_following(@post)
    respond_to { |format| format.turbo_stream }
  end
end
