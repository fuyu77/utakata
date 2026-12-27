# frozen_string_literal: true

class Users::SearchesController < ApplicationController
  before_action :authenticate_user!

  def show
    @keyword = params[:keyword]
    @users = User.like('name', @keyword).order(id: :desc).page(params[:page])
  end
end
