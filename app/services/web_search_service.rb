require "ferrum"
require "net/http"
require "json"

class WebSearchService
  SEARX_INSTANCE_URL = "http://localhost:8888".freeze

  def self.search(query)
    uri = URI("#{SEARX_INSTANCE_URL}/search")
    params = { q: query, format: "json", categories: "general", language: "en" }
    uri.query = URI.encode_www_form(params)

    response = Net::HTTP.get_response(uri)
    return JSON.parse(response.body) if response.is_a?(Net::HTTPSuccess)

    Rails.logger.error "Search failed: #{response.code}"
    nil
  rescue => e
    Rails.logger.error "Search exception: #{e.message}"
    nil
  end

  def self.fetch_page_content(url, browser:)
    browser.go_to(url)
    browser.network.wait_for_idle(duration: 2)

    # Strip heavy elements to save LLM tokens
    browser.execute("document.querySelectorAll('script, style, nav, footer, svg').forEach(el => el.remove());")
    
    # Use evaluate to ensure we get the string back
    text = browser.evaluate("document.body.innerText")

    return "" unless text.is_a?(String)

    text.gsub(/(\n\s*){3,}/, "\n\n").strip
  rescue => e
    Rails.logger.warn "Failed to fetch #{url}: #{e.message}"
    nil
  end
end