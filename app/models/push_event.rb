class PushEvent < ApplicationRecord
  belongs_to :actor, optional: true
  belongs_to :repository, optional: true

  validates :github_event_id, presence: true, uniqueness: true
  validates :data, presence: true
end
