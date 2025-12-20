require "parallel"

class RagSearchService
  # The service is initialized with an array of search provider classes.
  def initialize(query, search_provider_classes:, shared_context: nil)
    @query = query
    @search_providers = search_provider_classes
    @context = shared_context
    @embedding_service = EmbeddingService.new
  end

  def search_and_synthesize
    # 1. Search Web in Parallel
    # Use Parallel.map to call the search method on each provider concurrently.
    all_results = Parallel.map(@search_providers) do |provider|
      provider.search(@query)
    rescue => e
      Rails.logger.error "Search provider #{provider} failed: #{e.message}"
      nil # Ensure that if a provider fails, it doesn't stop the others.
    end

    # Aggregate, deduplicate, and select top results.
    combined_results = all_results.compact.flat_map { |res| res["results"] }
    unique_urls = combined_results.uniq { |res| res["url"] }.first(10).map { |res| res["url"] }

    return [ nil, [] ] if unique_urls.empty?

    full_text_buffer = ""

    # 2. Browser setup for scraping
    browser = Ferrum::Browser.new(timeout: 20, headless: true, process_timeout: 30)

    begin
      unique_urls.each do |url|
        # Check SharedContext (Memory -> Cache -> Scrape)
        content = fetch_content_safely(url, browser)

        if content.present?
          save_to_vector_db(url, content)
          # Add to immediate context buffer (truncated)
          full_text_buffer += "Source: #{url}\nContent: #{content.slice(0, 1500)}\n\n"
        end
      end
    ensure
      browser.quit
    end

    [ full_text_buffer, unique_urls ]
  end

  private

  # The fetch_content_safely method will try fetching content using the providers.
  # Since both of our current providers use the same underlying fetch logic, this provides redundancy.
  def fetch_content_safely(url, browser)
    if @context
      cached = @context.get_page(url)
      return cached if cached
    end

    # Attempt to fetch content using the first provider.
    # The current implementation has the fetch logic duplicated or shared,
    # but this structure would support providers with different fetching mechanisms.
    text = @search_providers.first.fetch_page_content(url, browser: browser)
    @context.cache_page(url, text) if @context && text
    text
  rescue => e
    Rails.logger.warn "RAG: Failed to fetch #{url}: #{e.message}"
    nil
  end

  def save_to_vector_db(url, content)
    # Check existence to avoid re-embedding
    return if WebDocument.exists?(url: url)

    embedding = @embedding_service.generate(content.slice(0, 2000))
    return unless embedding

    WebDocument.create!(url: url, content: content, embedding: embedding)
  rescue ActiveRecord::RecordNotUnique
    # Handled: Already exists
  rescue => e
    Rails.logger.error "RAG: Failed to save vector for #{url}: #{e.message}"
  end
end
