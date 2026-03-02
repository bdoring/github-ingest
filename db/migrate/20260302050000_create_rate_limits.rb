class CreateRateLimits < ActiveRecord::Migration[7.1]
  def change
    create_table :rate_limits do |t|
      t.datetime :reset_at
      t.integer :remaining_requests
      t.string :key, null: false, default: "github_public"

      t.timestamps
    end
    add_index :rate_limits, :key, unique: true
  end
end
