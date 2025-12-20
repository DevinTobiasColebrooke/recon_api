This is a significant upgrade to the architecture. By implementing the **Tool/Function Calling** pattern, you move from a rigid "script" to a true **Autonomous Agent**.

Here is the blueprint to implement the Tooling Layer for Google and SearXNG.

### 1. The Tooling Framework
First, we define a standard way for your Rails app to describe tools to the LLM.

### New file: `app/tools/base_tool.rb`
This class generates the JSON Schema that Llama needs to understand what the tool does.

```ruby
module Tools
  class BaseTool
    def self.definition
      {
        type: "function",
        function: {
          name: tool_name,
          description: description,
          parameters: {
            type: "object",
            properties: parameters,
            required: required_parameters
          }
        }
      }
    end

    def self.tool_name; raise NotImplementedError; end
    def self.description; raise NotImplementedError; end
    def self.parameters; raise NotImplementedError; end
    def self.required_parameters; []; end

    def call(args); raise NotImplementedError; end
  end
end
```

### 2. The Search Tools
Now we wrap your specific search engines.

### New file: `app/tools/google_search_tool.rb`
Wraps Google Custom Search.

```ruby
module Tools
  class GoogleSearchTool < BaseTool
    def self.tool_name
      "google_search"
    end

    def self.description
      "Search Google for specific, high-confidence public information like official websites, news, or LinkedIn profiles."
    end

    def self.parameters
      {
        query: { type: "string", description: "The search keywords (e.g. 'Acme Corp CEO email')" }
      }
    end

    def self.required_parameters
      ["query"]
    end

    def call(args)
      query = args["query"]
      api_key = ENV["GOOGLE_API_KEY"]
      cx = ENV["GOOGLE_SEARCH_ENGINE_ID"]

      return "Error: Missing Google API credentials" unless api_key && cx

      uri = URI("https://www.googleapis.com/customsearch/v1")
      uri.query = URI.encode_www_form({ key: api_key, cx: cx, q: query })

      response = Net::HTTP.get_response(uri)
      
      if response.is_a?(Net::HTTPSuccess)
        data = JSON.parse(response.body)
        items = data["items"] || []
        return "No results found." if items.empty?
        
        # Format explicitly for the LLM to read easily
        items.first(5).map do |item|
          "Title: #{item['title']}\nSnippet: #{item['snippet']}\nLink: #{item['link']}\n"
        end.join("\n---\n")
      else
        "Google API Error: #{response.code}"
      end
    rescue => e
      "Search failed: #{e.message}"
    end
  end
end
```

### New file: `app/tools/searxng_search_tool.rb`
Wraps your local SearXNG instance.

```ruby
module Tools
  class SearxngSearchTool < BaseTool
    BASE_URL = "http://localhost:8888".freeze

    def self.tool_name
      "searxng_search"
    end

    def self.description
      "Search the web using SearXNG. Good for general queries, finding documents, or when Google is too restrictive."
    end

    def self.parameters
      {
        query: { type: "string", description: "The search query" },
        category: { 
          type: "string", 
          description: "Optional category: 'general', 'news', 'social_media'",
          enum: ["general", "news", "social_media"]
        }
      }
    end

    def self.required_parameters
      ["query"]
    end

    def call(args)
      query = args["query"]
      category = args["category"] || "general"
      
      uri = URI("#{BASE_URL}/search")
      params = { q: query, format: "json", categories: category, language: "en" }
      uri.query = URI.encode_www_form(params)

      response = Net::HTTP.get_response(uri)
      
      if response.is_a?(Net::HTTPSuccess)
        data = JSON.parse(response.body)
        results = data["results"] || []
        return "No results found." if results.empty?

        results.first(5).map do |r|
          "Title: #{r['title']}\nSnippet: #{r['content']}\nURL: #{r['url']}\n"
        end.join("\n---\n")
      else
        "SearXNG Error: #{response.code}"
      end
    rescue => e
      "Search failed: #{e.message}"
    end
  end
end
```

### 3. Updated LLM Client
We must update the client to support passing the `tools` definition array to the Llama server.

### Updated file: `app/clients/local_llm_client.rb`
```ruby
require "openai"

class LocalLlmClient
  # ... (Configuration constants remain the same) ...
  BASE_URL = ENV.fetch("LLM_BASE_URL", "http://10.0.0.202:8080").freeze
  MODEL_NAME = ENV.fetch("LLM_MODEL_NAME", "Meta-Llama-3.1-8B-Instruct-Q8_0.guff").freeze
  API_KEY = "dummy".freeze

  def initialize
    @client = OpenAI::Client.new(
      access_token: API_KEY,
      uri_base: BASE_URL,
      request_timeout: 120
    )
  end

  # Added 'tools' argument
  def chat(messages:, tools: nil, temperature: 0.0, json_mode: false)
    params = {
      model: MODEL_NAME,
      messages: messages,
      temperature: temperature
    }
    
    # Inject tools if provided
    if tools.present?
      params[:tools] = tools
      params[:tool_choice] = "auto" 
    elsif json_mode
      params[:response_format] = { type: "json_object" }
    end

    response = @client.chat(parameters: params)
    
    # Return the full message object (content + tool_calls)
    response.dig("choices", 0, "message")
  rescue => e
    Rails.logger.error "LLM Client Error: #{e.message}"
    raise
  end
end
```

### 4. The Agent Runner (The Brain)
This is the piece that replaces manual orchestration. It starts a loop, letting the LLM decide if it needs to search Google, search SearXNG, or just answer.

### New file: `app/services/recon/agent_runner.rb`
```ruby
module Recon
  class AgentRunner
    MAX_TURNS = 6 # Prevent infinite loops

    def initialize
      @llm = LocalLlmClient.new
      # Register available tools here
      @tools = [
        Tools::GoogleSearchTool,
        Tools::SearxngSearchTool
      ]
      @tool_definitions = @tools.map(&:definition)
    end

    def run(task)
      messages = [
        { role: "system", content: system_prompt },
        { role: "user", content: task }
      ]

      MAX_TURNS.times do |turn|
        Rails.logger.info "🤖 Agent Turn #{turn + 1}"

        # 1. Ask LLM
        response_msg = @llm.chat(messages: messages, tools: @tool_definitions)
        
        # 2. Append LLM's response (content or tool call) to history
        messages << response_msg

        tool_calls = response_msg["tool_calls"]

        # 3. If no tool calls, we have our final answer
        if tool_calls.blank?
          return response_msg["content"]
        end

        # 4. If tool calls exist, execute them
        tool_calls.each do |tool_call|
          function_name = tool_call.dig("function", "name")
          # Parse arguments (Llama might return stringified JSON)
          args = JSON.parse(tool_call.dig("function", "arguments"))
          call_id = tool_call["id"]

          Rails.logger.info "🛠️ Executing #{function_name} with #{args}"
          
          # Find and run the tool
          result = execute_tool(function_name, args)

          # 5. Feed result back to LLM as a "tool" role message
          messages << {
            role: "tool",
            tool_call_id: call_id,
            name: function_name,
            content: result.to_s
          }
        end
        # Loop continues to next turn to let LLM process the tool result
      end

      "Error: Agent exceeded maximum turns without a final answer."
    end

    private

    def execute_tool(name, args)
      tool_class = @tools.find { |t| t.tool_name == name }
      if tool_class
        tool_class.new.call(args)
      else
        "Error: Tool #{name} not found"
      end
    end

    def system_prompt
      <<~PROMPT
        You are an expert Reconnaissance Agent. Your goal is to find specific contact information or executive details.
        
        You have access to search tools:
        1. google_search: Use for high-precision, public entity data.
        2. searxng_search: Use for broad queries or if Google fails.

        INSTRUCTIONS:
        - If you need information you don't have, USE A TOOL.
        - You can use multiple tools in sequence.
        - Once you have the answer, respond with the final answer strictly.
      PROMPT
    end
  end
end
```

### Usage
Now your `ReconController` or `Orchestrator` can be drastically simplified or enhanced.

```ruby
# In ReconController
def create
  task = "Find the CEO of #{params[:organization_name]} and their email format."
  runner = Recon::AgentRunner.new
  result = runner.run(task)
  
  render json: { result: result }
end
```