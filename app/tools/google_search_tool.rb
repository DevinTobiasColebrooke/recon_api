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
