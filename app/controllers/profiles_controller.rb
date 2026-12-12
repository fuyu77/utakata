# frozen_string_literal: true

class ProfilesController < ApplicationController
  before_action :authenticate_user!

  def edit; end

  def update
    if current_user.update(params.expect(user: %i[avatar name profile twitter_id]))
      redirect_to user_path(current_user), status: :see_other, notice: 'プロフィールを更新しました'
    else
      flash.now[:alert] = current_user.errors.full_messages
      respond_to do |format|
        format.html { render :edit, status: :unprocessable_content }
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace('toast', partial: 'layouts/toasts'), status: :unprocessable_content
        end
      end
    end
  end
end
