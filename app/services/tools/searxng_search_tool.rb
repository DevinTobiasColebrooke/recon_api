module Tools
  class SearxngSearchTool < BaseTool
    def self.tool_name
      "searxng_search"
    end

    def self.description
      "Search the web using SearXNG. Use this for broad queries, finding documents/PDFs, or when Google is too restrictive."
    end

    def self.parameters
      {
        query: { type: :string, description: "The search query" }
      }
    end

    def self.required_parameters
      [ "query" ]
    end

    def call(args)
      query = args["query"]
      results = WebSearchService.search(query)

      if results && results["results"].any?
        results["results"].first(5).map do |r|
          "Title: #{r['title']}\nURL: #{r['url']}\nSnippet: #{r['content']}"
        end.join("\n---\n")
      else
        "No results found on SearXNG."
      end
    rescue => e
      "SearXNG Error: #{e.message}"
    end
  end
end
