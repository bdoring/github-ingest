require 'net/http'

# A simple, dependency-free client for interacting with the GitHub API.
class GithubClient
  API_URL = 'https://api.github.com/events'.freeze

  def fetch_events
    uri = URI(API_URL)
    response = make_request(uri)

    return [] unless response.is_a?(Net::HTTPSuccess)

    parse_response(response.body)
  rescue StandardError => e
    Rails.logger.error("GithubClient Error: #{e.message}")
    []
  end

  private

  def make_request(uri)
    request = Net::HTTP::Get.new(uri)
    request['User-Agent'] = 'StrongMind-Github-Ingest'
    request['Accept'] = 'application/vnd.github.v3+json'

    Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
      http.request(request)
    end
  end

  def parse_response(body)
    JSON.parse(body)
  end
end
