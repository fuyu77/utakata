# frozen_string_literal: true

class RemoveLegacyFollowColumns < ActiveRecord::Migration[8.1]
  def up
    # 既存の処理が終わるのを待って後続のリクエストを詰まらせない。
    execute 'LOCK TABLE follows IN ACCESS EXCLUSIVE MODE NOWAIT'
    remove_columns :follows, :blocked, :follower_type
  end

  def down
    raise ActiveRecord::IrreversibleMigration, '旧カラムを参照しないアプリまでロールバックしてください'
  end
end
