class CreateEnrichmentTables < ActiveRecord::Migration[7.1]
  def change
    # Create Actors table
    create_table :actors do |t|
      t.bigint :github_id, null: false
      t.jsonb :data
      t.timestamps
    end
    add_index :actors, :github_id, unique: true

    # Create Repositories table
    create_table :repositories do |t|
      t.bigint :github_id, null: false
      t.jsonb :data
      t.timestamps
    end
    add_index :repositories, :github_id, unique: true

    # Add Foreign Keys to PushEvents
    # We allow these to be null in case enrichment fails or is skipped
    add_reference :push_events, :actor, foreign_key: true, null: true
    add_reference :push_events, :repository, foreign_key: true, null: true
  end
end