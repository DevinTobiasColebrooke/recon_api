require "net/http"
require "json"
require "uri"

class GoogleCustomSearchService
  # Fetch from encrypted credentials
  API_KEY = Rails.application.credentials.dig(:google, :search, :api_key).freeze
  SEARCH_ENGINE_ID = Rails.application.credentials.dig(:google, :search, :search_engine_id).freeze
  BASE_URL = "https://www.googleapis.com/customsearch/v1".freeze

  def self.search(query)
    # Fail gracefully if keys are missing
    if API_KEY.blank? || SEARCH_ENGINE_ID.blank?
      Rails.logger.error "Google Custom Search credentials missing."
      return nil
    end

    uri = URI(BASE_URL)
    params = {
      key: API_KEY,
      cx: SEARCH_ENGINE_ID,
      q: query,
      num: 10
    }
    uri.query = URI.encode_www_form(params)

    response = Net::HTTP.get_response(uri)

    if response.is_a?(Net::HTTPSuccess)
      body = JSON.parse(response.body)
      items = body["items"] || []
      transformed_results = items.map do |item|
        {
          "url" => item["link"],
          "title" => item["title"],
          "snippet" => item["snippet"]
        }
      end
      { "results" => transformed_results }
    else
      Rails.logger.error "Google Custom Search failed: #{response.code} #{response.body}"
      nil
    end
  rescue => e
    Rails.logger.error "Google Custom Search exception: #{e.message}"
    nil
  end

  def self.fetch_page_content(url, browser:)
    WebSearchService.fetch_page_content(url, browser: browser)
  end
end

