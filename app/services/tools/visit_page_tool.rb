module Tools
  class VisitPageTool < BaseTool
    def self.tool_name
      "visit_page"
    end

    def self.description
      "Visit a specific URL and extract its text content. Use this to read a page found in search results to get detailed information."
    end

    def self.parameters
      {
        url: { type: :string, description: "The URL to visit." }
      }
    end

    def self.required_parameters
      [ "url" ]
    end

    def call(args)
      url = args["url"]
      browser = Ferrum::Browser.new(timeout: 20, headless: true, process_timeout: 30)

      begin
        content = WebSearchService.fetch_page_content(url, browser: browser)
        if content.present?
          "Page Content for #{url}:\n#{content.slice(0, 4000)}..." # Limit tokens
        else
          "Visited #{url} but found no readable text."
        end
      rescue => e
        "Error visiting page: #{e.message}"
      ensure
        browser.quit
      end
    end
  end
end
