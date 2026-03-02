require 'net/http'
require 'addressable/uri'

# A simple client for interacting with the GitHub API.
class GithubClient
  API_URL = 'https://api.github.com/events'.freeze

  def fetch_events
    uri = URI(API_URL)
    response = make_request(uri)

    unless response.is_a?(Net::HTTPSuccess)
      Rails.logger.warn("GithubClient Failure: #{response.code} #{response.message}")
      return []
    end

    parse_response(response.body)
  rescue StandardError => e
    Rails.logger.error("GithubClient Error: #{e.message}")
    []
  end

  def fetch_resource(url)
    # Use Addressable to parse and normalize the URL (handling unsafe chars like brackets)
    uri = URI(Addressable::URI.parse(url).normalize.to_s)
    response = make_request(uri)
    unless response.is_a?(Net::HTTPSuccess)
      Rails.logger.warn("GithubClient Resource Failure: #{response.code} #{response.message}")
      return nil
    end

    parse_response(response.body)
  rescue StandardError => e
    Rails.logger.error("GithubClient Error: #{e.message}")
    nil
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
