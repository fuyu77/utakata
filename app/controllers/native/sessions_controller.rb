# frozen_string_literal: true

class Native::SessionsController < ApplicationController
  def show
    redirect_to new_user_session_path unless user_signed_in?
  end
end
