# frozen_string_literal: true

class AddUniqueFollowTargetIndex < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    if select_value("SELECT EXISTS (SELECT 1 FROM follows WHERE blocked OR follower_type <> 'User')")
      raise ActiveRecord::MigrationError, 'blocked または follower_type に移行できないデータがあります'
    end

    add_index :follows, %i[follower_id followable_type followable_id],
              unique: true, name: 'index_follows_on_follower_id_and_target', algorithm: :concurrently
  end

  def down
    remove_index :follows, name: 'index_follows_on_follower_id_and_target', algorithm: :concurrently
  end
end
