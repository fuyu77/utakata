# frozen_string_literal: true

class Users::SearchController < ApplicationController
  before_action :authenticate_user!

  def index
    @keyword = params[:keyword]
    @users = User.visible_to(current_user).like('name', params[:keyword]).order(id: :desc).page(params[:page])
  end
end
