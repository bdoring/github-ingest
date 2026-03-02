class Repository < ApplicationRecord
  has_many :push_events
  validates :github_id, presence: true, uniqueness: true
  validates :data, presence: true
end
