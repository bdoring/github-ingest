require 'net/http'
require 'addressable/uri'

# A simple client for interacting with the GitHub API.
class GithubClient
  API_URL = 'https://api.github.com/events'.freeze

  def initialize
    @rate_limit = RateLimit.global
  end

  def fetch_events
    return [] if rate_limited?('during event fetch')

    uri = URI(API_URL)
    response = make_request(uri)

    return [] unless successful_response?(response)

    parse_response(response.body)
  rescue StandardError => e
    Rails.logger.error("GithubClient Error: #{e.message}")
    []
  end

  def fetch_resource(url)
    return nil if rate_limited?('during resource fetch')

    # Use Addressable to parse and normalize the URL (handling unsafe chars like brackets)
    uri = URI(Addressable::URI.parse(url).normalize.to_s)
    response = make_request(uri)
    
    return nil unless successful_response?(response)

    parse_response(response.body)
  rescue StandardError => e
    Rails.logger.error("GithubClient Error: #{e.message}")
    nil
  end

  private

  def rate_limited?(context = nil)
    return false unless @rate_limit.limited?

    message = "GithubClient: Rate limit is active"
    message += " #{context}" if context
    message += ". Skipping request. Resets at #{@rate_limit.reset_at}."
    Rails.logger.info(message)
    true
  end

  def successful_response?(response)
    return true if response.is_a?(Net::HTTPSuccess)

    Rails.logger.warn("GithubClient Failure: #{response.code} #{response.message}")
    false
  end

  def make_request(uri)
    request = Net::HTTP::Get.new(uri)
    request['User-Agent'] = 'StrongMind-Github-Ingest'
    request['Accept'] = 'application/vnd.github.v3+json'

    response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
      http.request(request)
    end
    @rate_limit.update_from_response(response)
    response
  end

  def parse_response(body)
    JSON.parse(body)
  end
end
