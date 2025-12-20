require "net/http"
require "json"
require "uri"

class GoogleCustomSearchService
  API_KEY = "AIzaSyAkzPXo8P763ayj2ehXSh-Dkx7b7IvZobw".freeze
  SEARCH_ENGINE_ID = "17ba501fdf95c4292".freeze
  BASE_URL = "https://www.googleapis.com/customsearch/v1".freeze

  def self.search(query)
    uri = URI(BASE_URL)
    params = {
      key: API_KEY,
      cx: SEARCH_ENGINE_ID,
      q: query,
      num: 10 # Request 10 results
    }
    uri.query = URI.encode_www_form(params)

    response = Net::HTTP.get_response(uri)

    if response.is_a?(Net::HTTPSuccess)
      body = JSON.parse(response.body)
      # Transform the response to match the format expected by RagSearchService
      # The RagSearchService expects a hash with a "results" key, which contains an array of hashes,
      # with each hash having at least a "url" key.
      items = body["items"] || []
      transformed_results = items.map do |item|
        {
          "url" => item["link"],
          "title" => item["title"],
          "snippet" => item["snippet"]
        }
      end
      return { "results" => transformed_results }
    else
      Rails.logger.error "Google Custom Search failed: #{response.code} #{response.body}"
      nil
    end
  rescue => e
    Rails.logger.error "Google Custom Search exception: #{e.message}"
    nil
  end

  # This class does not handle page fetching directly, as RagSearchService uses a shared browser instance.
  # We can rely on the search provider interface defined in RagSearchService to handle this.
  # For this service, we will just pass this responsibility to the generic WebSearchService fetcher logic.
  def self.fetch_page_content(url, browser:)
    WebSearchService.fetch_page_content(url, browser: browser)
  end
end
