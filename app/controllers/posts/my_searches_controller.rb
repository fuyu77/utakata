# frozen_string_literal: true

class Posts::MySearchesController < ApplicationController
  before_action :authenticate_user!

  def show
    @keyword = params[:keyword]
    @posts = current_user.posts
                         .includes(:followings)
                         .like('tanka', params[:keyword])
                         .order(id: :desc)
                         .page(params[:page])
  end
end
