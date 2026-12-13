# frozen_string_literal: true

class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
  before_action :configure_permitted_parameters, if: :devise_controller?

  helper_method :blocked_ids_for_counts

  protected

  def blocked_ids_for_counts
    @blocked_ids_for_counts ||= current_user ? current_user.blocks.pluck(:blocked_user_id).to_set : Set.new
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
  end
end
