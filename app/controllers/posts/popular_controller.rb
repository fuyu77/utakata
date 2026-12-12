# frozen_string_literal: true

class Posts::PopularController < ApplicationController
  def index
    @posts = Post.visible_to(current_user).includes(:user, :followings)
                 .joins(:popular_post)
                 .order('popular_posts.position')
  end
end
