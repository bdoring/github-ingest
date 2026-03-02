class RateLimit < ApplicationRecord
  GITHUB_PUBLIC_KEY = "github_public".freeze

  validates :key, presence: true, uniqueness: true

  def self.global
    find_or_create_by(key: GITHUB_PUBLIC_KEY)
  end

  def limited?
    # Explicitly use UTC to compare with the stored UTC timestamp, avoiding local timezone issues.
    reset_at.present? && Time.now.utc < reset_at
  end

  def update_from_response(response)
    remaining_requests = response['x-ratelimit-remaining']&.to_i
    reset_epoch = response['x-ratelimit-reset']&.to_i

    updates = { remaining_requests: remaining_requests }

    if rate_limit_exhausted?(response, reset_epoch, remaining_requests)
      updates[:reset_at] = Time.at(reset_epoch).utc
    elsif rate_limit_healthy?(response, remaining_requests)
      updates[:reset_at] = nil
    end

    update(updates)
  end

  private

  def rate_limit_exhausted?(response, reset_epoch, remaining_requests)
    reset_epoch && (response.code == '403' || remaining_requests == 0)
  end

  def rate_limit_healthy?(response, remaining_requests)
    response.code == '200' && remaining_requests.to_i > 0
  end
end
