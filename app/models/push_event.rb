class PushEvent < ApplicationRecord
  validates :github_event_id, presence: true, uniqueness: true
  validates :data, presence: true
end
