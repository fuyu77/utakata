# frozen_string_literal: true

class CreateBlocks < ActiveRecord::Migration[8.1]
  def change
    create_table :blocks do |t|
      t.references :blocker_user, null: false, index: false, foreign_key: { to_table: :users, on_delete: :cascade }
      t.references :blocked_user, null: false, foreign_key: { to_table: :users, on_delete: :cascade }
      t.timestamps

      t.index %i[blocker_user_id blocked_user_id], unique: true
      t.check_constraint 'blocker_user_id <> blocked_user_id', name: 'blocks_prevent_self_block'
    end
  end
end
