# frozen_string_literal: true

class BlockMailer < ApplicationMailer
  def created(blocker_id, blocked_id)
    @blocker_id = blocker_id
    @blocked_id = blocked_id
    mail(to: 'utakatanka@gmail.com', subject: 'Utakataで歌人がブロックされました')
  end
end
