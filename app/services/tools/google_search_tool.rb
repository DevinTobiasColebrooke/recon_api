module Tools
  class GoogleSearchTool < BaseTool
    def self.tool_name
      "google_search"
    end

    def self.description
      "Search Google for specific, high-confidence public information like official websites, news, or reports."
    end

    def self.parameters
      {
        query: { type: :string, description: "The search keywords." }
      }
    end

    def self.required_parameters
      [ "query" ]
    end

    def call(args)
      # Ensure we are using the keys injected by the batch file
      # Note: The service might have hardcoded keys in the previous file version.
      # We override/ensure them here or update the service.

      # Let's check if the Service supports dynamic keys or if we need to update it.
      # Updating the Service is cleaner.

      query = args["query"]
      results = GoogleCustomSearchService.search(query)

      if results && results["results"].any?
        results["results"].first(5).map do |item|
          "Title: #{item['title']}\nLink: #{item['url']}\nSnippet: #{item['snippet']}"
        end.join("\n---\n")
      else
        "No results found on Google."
      end
    rescue => e
      "Google Search Error: #{e.message}"
    end
  end
end
