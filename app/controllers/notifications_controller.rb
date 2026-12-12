# frozen_string_literal: true

class NotificationsController < ApplicationController
  before_action :authenticate_user!

  def index
    @notifications = Follow.notifications_for(current_user)
                           .includes(:followable, :follower)
                           .order(id: :desc)
                           .page(params[:page])
    Follow.notifications_for(current_user).where(read: false).update_all(read: true)
  end
end
