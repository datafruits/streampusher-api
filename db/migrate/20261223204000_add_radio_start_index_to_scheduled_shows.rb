class AddRadioStartIndexToScheduledShows < ActiveRecord::Migration[7.0]
  disable_ddl_transaction!

  def change
    add_index :scheduled_shows, [:radio_id, :start_at], algorithm: :concurrently
  end
end
