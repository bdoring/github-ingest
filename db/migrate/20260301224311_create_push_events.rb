class CreatePushEvents < ActiveRecord::Migration[7.1]
  def change
    create_table :push_events do |t|
      t.string :github_event_id
      t.jsonb :data

      t.timestamps
    end
    add_index :push_events, :github_event_id, unique: true
  end
end
