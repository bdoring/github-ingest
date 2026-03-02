class AddStructuredDataToPushEvents < ActiveRecord::Migration[7.1]
  def change
    add_column :push_events, :github_repository_id, :bigint
    add_column :push_events, :github_push_id, :bigint
    add_column :push_events, :ref, :string
    add_column :push_events, :head, :string
    add_column :push_events, :before, :string
  end
end
