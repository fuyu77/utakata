# frozen_string_literal: true

class BlockMailer < ApplicationMailer
  def created(blocker_user_id, blocked_user_id)
    @blocker_user_id = blocker_user_id
    @blocked_user_id = blocked_user_id
    mail(to: 'utakatanka@gmail.com', subject: 'Utakataで歌人がブロックされました')
  end
end
