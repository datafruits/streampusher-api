class CreateStreams < ActiveRecord::Migration[7.2]
  def change
    create_table :streams do |t|
      t.timestamps
      t.string :name, null: false
      t.string :url, null: false
    end
  end
end
