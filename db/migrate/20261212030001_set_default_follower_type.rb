# frozen_string_literal: true

class SetDefaultFollowerType < ActiveRecord::Migration[8.1]
  def up
    # 新旧のアプリが混在する間、follower_type を省略した書き込みも受け付ける。
    execute "SET LOCAL lock_timeout = '1s'"
    change_column_default :follows, :follower_type, 'User'
  end

  def down
    execute "SET LOCAL lock_timeout = '1s'"
    change_column_default :follows, :follower_type, nil
  end
end
