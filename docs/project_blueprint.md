Here is a synopsis of the **Recon API** application we have designed.

### Program Overview
**Recon API** is an intelligent, ethical reconnaissance agent built on **Rails 8**. Its primary function is to locate contact email addresses for organizations (specifically tax-exempt or non-profit entities) by connecting to a locally hosted Large Language Model (Llama 3.1).

Unlike a standard web scraper that simply looks for `mailto:` links, this application mimics human investigative logic. If it cannot find a direct email address, it switches to a "Deep Reconnaissance" mode to deduce the likely email based on leadership information and corporate email patterns.

### The "Detective" Workflow
The application operates on a **Hybrid Agentic Architecture**, meaning it uses specific sub-agents to perform distinct tasks within a shared context to avoid redundant scraping.

1.  **Phase 1: Direct Discovery (The "Easy" Way)**
    *   **Agent:** `DirectFinder`
    *   **Action:** Searches the web and the organization's website for explicit contact information (e.g., `info@nonprofit.org`).
    *   **Outcome:** If found, the process ends successfully.

2.  **Phase 2: Deep Reconnaissance (The "Hard" Way)**
    *   If Phase 1 fails, the **Orchestrator** triggers two parallel agents:
    *   **Agent A (`ExecutiveProfiler`):** Browses "About Us" or "Team" pages to identify the CEO, President, or Executive Director.
    *   **Agent B (`PatternAnalyst`):** Scours the site for *any* email address (e.g., `press@` or `support@`) to determine the domain's email format (e.g., `firstname.lastname@domain.org`).

3.  **Phase 3: Identity Synthesis (The Deduction)**
    *   **Agent:** `IdentitySynthesizer`
    *   **Action:** It takes the specific executive's name found by Agent A and applies the email format found by Agent B.
    *   **Outcome:** It generates a highly probable email address (e.g., `jane.doe@nonprofit.org`) even though that specific email was never published on the web.

### Technical Architecture (Rails 8 Native)
The system is designed for performance, cost-efficiency, and privacy.

*   **Brain:** Uses a **Local LLM (Llama 3.1)** via `ruby-openai` to analyze text and extract entities, ensuring data privacy and zero API costs.
*   **Memory (Short-Term):** Uses **PostgreSQL with `pgvector`** to store embeddings of scraped web pages, allowing the AI to "read" and query the website content intelligently (RAG - Retrieval Augmented Generation).
*   **Memory (Long-Term):** Uses **Solid Cache** (Rails 8 default) to cache search results and scraped HTML for 24 hours. This prevents the system from ethically burdening a target website with repeated requests.
*   **Eyes:** Uses **Ferrum** (Headless Chrome) to browse modern, JavaScript-heavy websites.

### Primary Objectives
1.  **Resilience:** To find contact information when standard scraping fails.
2.  **Ethics:** To strictly log every action and result (`ReconnaissanceLog`) and respect website resources by caching data heavily.
3.  **Automation:** To provide a simple API endpoint (`POST /recon`) that abstracts away the complex multi-step investigation process.
Here are the UML diagrams representing the **Rails 8 Native Recon API**.

### 1. Sequence Diagram (The Workflow)
This diagram illustrates the "Detective" logic. It shows how the Orchestrator tries the direct method first, and only engages the complex "Deep Recon" agents if necessary.

```mermaid
sequenceDiagram
    autonumber
    participant C as Client
    participant API as ReconController
    participant O as Orchestrator
    participant Cache as Rails Cache
    participant DF as Agent: DirectFinder
    participant Deep as Agents: Exec & Pattern
    participant IS as Agent: Synthesizer
    participant DB as Database (Logs)

    C->>API: POST /recon (Org Name)
    API->>O: call()
    
    O->>Cache: Fetch(key)
    
    alt Cache Hit
        Cache-->>O: Return Saved Result
    else Cache Miss
        note over O: Phase 1: Direct Discovery
        O->>DF: call()
        DF-->>O: Result (Email or nil)

        opt If Direct Search Fails
            note over O: Phase 2: Deep Reconnaissance
            par Parallel Execution
                O->>Deep: ExecutiveProfiler.call()
                O->>Deep: PatternAnalyst.call()
            end
            Deep-->>O: {name: "Jane Doe"}
            Deep-->>O: {format: "first.last"}
            
            note over O: Phase 3: Synthesis
            O->>IS: Synthesize(Name, Format)
            IS-->>O: Result (jane.doe@org.com)
        end
        
        O->>DB: Create ReconnaissanceLog
        O->>Cache: Write Result
    end
    
    O-->>API: JSON Result
    API-->>C: 200 OK
```

---

### 2. Class Diagram (The Code Blueprint)
This diagram shows the relationship between the Orchestrator, the specialized Agents, and the shared Infrastructure services.

```mermaid
classDiagram
    %% Core Controller and Manager
    class ReconController {
        +create()
    }
    class Orchestrator {
        -SharedContext context
        +call()
        -perform_recon()
    }

    %% Agents
    namespace Agents {
        class DirectFinder {
            +call()
        }
        class ExecutiveProfiler {
            +call()
        }
        class PatternAnalyst {
            +call()
        }
        class IdentitySynthesizer {
            +call()
        }
    }

    %% Infrastructure & Services
    class RagSearchService {
        +search_and_synthesize()
    }
    class WebSearchService {
        +search()
        +fetch_page_content()
    }
    class SharedContext {
        +cache_page()
        +get_page()
    }
    class LocalLlmClient {
        +chat()
        +healthy?()
    }
    class EmbeddingService {
        +generate()
    }

    %% Models
    class WebDocument {
        +url
        +content
        +embedding : vector(768)
    }
    class ReconnaissanceLog {
        +organization_name
        +result_email
        +logs : jsonb
    }

    %% Relationships
    ReconController --> Orchestrator : Invokes
    Orchestrator --> DirectFinder : Phase 1
    Orchestrator --> ExecutiveProfiler : Phase 2
    Orchestrator --> PatternAnalyst : Phase 2
    Orchestrator --> IdentitySynthesizer : Phase 3
    
    Orchestrator --* SharedContext : Manages
    
    DirectFinder ..> RagSearchService : Uses
    ExecutiveProfiler ..> RagSearchService : Uses
    PatternAnalyst ..> RagSearchService : Uses
    
    RagSearchService --> WebSearchService : Fetches HTML
    RagSearchService --> SharedContext : Checks/Saves HTML
    RagSearchService --> EmbeddingService : Embeds Content
    RagSearchService --> WebDocument : Persists Vectors
    
    EmbeddingService --> LocalLlmClient : API Call
    
    Orchestrator --> ReconnaissanceLog : Creates Audit Trail
```

### Key Relationships Explained:

1.  **The Orchestrator & SharedContext:** The `Orchestrator` initializes the `SharedContext` once. This context object is passed into every Agent (`DirectFinder`, `ExecutiveProfiler`, etc.). This ensures that if `DirectFinder` scrapes the "About Us" page, `ExecutiveProfiler` reads it from memory instead of scraping it again.
2.  **RAG Service & Vectors:** The Agents don't scrape the web directly; they ask the `RagSearchService`. This service handles the complexity of checking the cache, running the headless browser (`Ferrum`), generating vectors via `EmbeddingService`, and saving them to `WebDocument`.
3.  **Local LLM Client:** This is the bottleneck/cost-center. Both the Agents (for chat/logic) and the `EmbeddingService` (for vectors) rely on `LocalLlmClient` to talk to your Llama 3.1 instance.

### 1. Database Migrations & Models

Run the following to generate the migration files:
```bash
bin/rails generate migration EnableVectorExtension
bin/rails generate migration CreateWebDocuments
bin/rails generate migration CreateReconnaissanceLogs
```

Then populate them:

### Updated file: `db/migrate/[timestamp]_enable_vector_extension.rb`
```ruby
class EnableVectorExtension < ActiveRecord::Migration[8.0]
  def change
    enable_extension "pgvector"
  end
end
```

### Updated file: `db/migrate/[timestamp]_create_web_documents.rb`
```ruby
class CreateWebDocuments < ActiveRecord::Migration[8.0]
  def change
    create_table :web_documents do |t|
      t.string :url, null: false
      t.text :content
      # 768 dimensions (Standard for Llama 3 / Nomic Embeddings)
      t.vector :embedding, limit: 768
      t.timestamps
    end
    
    add_index :web_documents, :url, unique: true
    # HNSW Index for fast similarity search
    add_index :web_documents, :embedding, using: :hnsw, opclass: :vector_l2_ops
  end
end
```

### Updated file: `db/migrate/[timestamp]_create_reconnaissance_logs.rb`
```ruby
class CreateReconnaissanceLogs < ActiveRecord::Migration[8.0]
  def change
    create_table :reconnaissance_logs do |t|
      t.string :organization_name, null: false
      t.string :domain
      t.string :location
      t.string :result_email
      t.string :method
      t.jsonb :logs, default: []
      t.timestamps
      
      t.index :organization_name
    end
  end
end
```

### New file: `app/models/web_document.rb`
```ruby
class WebDocument < ApplicationRecord
  has_neighbors :embedding
  validates :url, presence: true, uniqueness: true
end
```

### New file: `app/models/reconnaissance_log.rb`
```ruby
class ReconnaissanceLog < ApplicationRecord
  validates :organization_name, presence: true
end
```

---

### 2. Infrastructure Services

### New file: `app/clients/local_llm_client.rb`
Centralized connection to your local Llama instance.

```ruby
require "openai"

class LocalLlmClient
  # Local Configuration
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

  def chat(messages:, temperature: 0.0, json_mode: false)
    params = {
      model: MODEL_NAME,
      messages: messages,
      temperature: temperature
    }
    
    if json_mode
      params[:response_format] = { type: "json_object" }
      # Ensure system prompt asks for JSON to avoid model confusion
      unless messages.any? { |m| m[:role] == "system" && m[:content].downcase.include?("json") }
        if messages.first[:role] == "system"
          messages.first[:content] += " Respond strictly in valid JSON."
        end
      end
    end

    response = @client.chat(parameters: params)
    content = response.dig("choices", 0, "message", "content")
    
    raise "LLM returned empty response" if content.blank?
    content.strip
  rescue Faraday::ConnectionFailed
    Rails.logger.error "LocalLlmClient: Connection refused at #{BASE_URL}"
    raise
  end

  def healthy?
    chat(messages: [{ role: "user", content: "ping" }])
    true
  rescue
    false
  end
end
```

### New file: `app/services/embedding_service.rb`
```ruby
class EmbeddingService
  def generate(text)
    return nil if text.blank?

    # Using the same client config as the Chat service
    client = OpenAI::Client.new(
      access_token: LocalLlmClient::API_KEY,
      uri_base: LocalLlmClient::BASE_URL,
      request_timeout: 30
    )

    # Assumes Llama Server supports /v1/embeddings
    response = client.embeddings(
      parameters: {
        model: LocalLlmClient::MODEL_NAME,
        input: text.slice(0, 8000) # Truncate to avoid context overflow
      }
    )

    response.dig("data", 0, "embedding")
  rescue => e
    Rails.logger.error "EmbeddingService: Failed to generate embedding: #{e.message}"
    nil
  end
end
```

### New file: `app/services/recon/shared_context.rb`
Uses the standard `Rails.cache` (backed by Solid Cache) to prevent re-scraping.

```ruby
module Recon
  class SharedContext
    # Cache HTML content for 24 hours to be ethical
    TTL = 24.hours

    def initialize(org_name)
      @org_name = org_name
      @local_memory = {}
    end

    def cache_page(url, content)
      return if content.blank?
      @local_memory[url] = content
      Rails.cache.write(cache_key(url), content, expires_in: TTL)
    end

    def get_page(url)
      @local_memory[url] || Rails.cache.read(cache_key(url))
    end

    private

    def cache_key(url)
      "recon_html/#{Digest::MD5.hexdigest(url)}"
    end
  end
end
```

---

### 3. Search & RAG Engine

### New file: `app/services/web_search_service.rb`
Handles external API calls (SearXNG/Google) and Scraping (Ferrum).

```ruby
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
    text = browser.execute("return document.body.innerText")
    
    text.gsub(/(\n\s*){3,}/, "\n\n").strip
  rescue => e
    Rails.logger.warn "Failed to fetch #{url}: #{e.message}"
    nil
  end
end
```

### New file: `app/services/rag_search_service.rb`
```ruby
require "parallel"

class RagSearchService
  def initialize(query, search_provider_class:, shared_context: nil)
    @query = query
    @search_provider = search_provider_class
    @context = shared_context
    @embedding_service = EmbeddingService.new
  end

  def search_and_synthesize
    # 1. Search Web
    results = @search_provider.search(@query)
    return [nil, []] unless results && results["results"]&.any?

    top_urls = results["results"].first(5).map { |r| r["url"] }
    full_text_buffer = ""
    
    # 2. Browser setup
    browser = Ferrum::Browser.new(timeout: 20, headless: true, process_timeout: 30)
    
    begin
      top_urls.each do |url|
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

    [full_text_buffer, top_urls]
  end

  private

  def fetch_content_safely(url, browser)
    if @context
      cached = @context.get_page(url)
      return cached if cached
    end

    text = @search_provider.fetch_page_content(url, browser: browser)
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
```

---

### 4. The Agents (Logic)

### New file: `app/services/recon/agents/direct_finder.rb`
```ruby
module Recon
  module Agents
    class DirectFinder
      def initialize(org_name, location, shared_context)
        @org_name = org_name
        @location = location
        @context = shared_context
        @llm = LocalLlmClient.new
      end

      def call
        query = "contact email for \"#{@org_name}\" #{@location}"
        rag = RagSearchService.new(query, search_provider_class: WebSearchService, shared_context: @context)
        context, _ = rag.search_and_synthesize
        return nil if context.blank?

        prompt = "Extract the contact email for #{@org_name}. Return JSON: { \"email\": \"...\" }."
        
        response = @llm.chat(messages: [{ role: "system", content: prompt }, { role: "user", content: context }], json_mode: true)
        JSON.parse(response)["email"] rescue nil
      end
    end
  end
end
```

### New file: `app/services/recon/agents/executive_profiler.rb`
```ruby
module Recon
  module Agents
    class ExecutiveProfiler
      def initialize(org_name, shared_context)
        @org_name = org_name
        @context = shared_context
        @llm = LocalLlmClient.new
      end

      def call
        query = "CEO Executive Director President of \"#{@org_name}\""
        rag = RagSearchService.new(query, search_provider_class: WebSearchService, shared_context: @context)
        context, _ = rag.search_and_synthesize
        return nil if context.blank?

        prompt = "Identify the CEO or President of #{@org_name}. Return JSON: { \"name\": \"Full Name\", \"title\": \"Title\" }."
        
        response = @llm.chat(messages: [{ role: "system", content: prompt }, { role: "user", content: context }], json_mode: true)
        JSON.parse(response)["name"] ? JSON.parse(response).symbolize_keys : nil rescue nil
      end
    end
  end
end
```

### New file: `app/services/recon/agents/pattern_analyst.rb`
```ruby
module Recon
  module Agents
    class PatternAnalyst
      def initialize(org_name, domain, shared_context)
        @org_name = org_name
        @domain = domain
        @context = shared_context
        @llm = LocalLlmClient.new
      end

      def call
        query = "media support contact email \"#{@org_name}\""
        rag = RagSearchService.new(query, search_provider_class: WebSearchService, shared_context: @context)
        context, _ = rag.search_and_synthesize
        return nil if context.blank?

        prompt = "Analyze emails in text for #{@org_name}. Return JSON: { \"domain\": \"example.com\", \"format\": \"first.last\" }."
        
        response = @llm.chat(messages: [{ role: "system", content: prompt }, { role: "user", content: context }], json_mode: true)
        JSON.parse(response)["domain"] ? JSON.parse(response).symbolize_keys : nil rescue nil
      end
    end
  end
end
```

### New file: `app/services/recon/agents/identity_synthesizer.rb`
```ruby
module Recon
  module Agents
    class IdentitySynthesizer
      def initialize(exec, pattern, shared_context)
        @name = exec[:name]
        @format = pattern[:format]
        @domain = pattern[:domain]
        @llm = LocalLlmClient.new
      end

      def call
        prompt = "Create email for Name: #{@name}, Format: #{@format}, Domain: #{@domain}. Return JSON: { \"email\": \"...\" }"
        response = @llm.chat(messages: [{ role: "system", content: prompt }], json_mode: true)
        JSON.parse(response)["email"] rescue nil
      end
    end
  end
end
```

---

### 5. The Orchestrator

### New file: `app/services/recon/orchestrator.rb`
```ruby
module Recon
  class Orchestrator
    # Cache key expiration
    CACHE_TTL = 24.hours

    def initialize(org_name, domain: nil, location: nil)
      @org_name = org_name
      @domain = domain
      @location = location
      @logs = []
      @context = SharedContext.new(org_name)
    end

    def call
      cache_key = "recon/v1/#{@org_name.parameterize}/#{@domain}"
      
      # Utilizing Rails 8 Native Solid Cache
      Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) do
        perform_recon
      end
    rescue => e
      log("Critical Orchestrator Error: #{e.message}")
      failure
    end

    private

    def perform_recon
      log "Starting search for #{@org_name}"
      
      # --- Phase 1: Direct ---
      begin
        email = Agents::DirectFinder.new(@org_name, @location, @context).call
        if email
          log "Found direct: #{email}"
          return success(email, "direct")
        end
      rescue => e
        log "DirectFinder Agent failed: #{e.message}"
      end

      # --- Phase 2: Deep Recon ---
      log "Direct failed. Running Deep Recon..."
      exec = nil
      pattern = nil

      begin
        exec = Agents::ExecutiveProfiler.new(@org_name, @context).call
        log(exec ? "Found Exec: #{exec[:name]}" : "Exec not found")
      rescue => e
        log "ExecutiveProfiler Agent failed: #{e.message}"
      end

      begin
        pattern = Agents::PatternAnalyst.new(@org_name, @domain, @context).call
        log(pattern ? "Found Pattern: #{pattern[:format]}" : "Pattern not found")
      rescue => e
        log "PatternAnalyst Agent failed: #{e.message}"
      end
      
      # --- Phase 3: Synthesis ---
      if exec && pattern
        begin
          email = Agents::IdentitySynthesizer.new(exec, pattern, @context).call
          if email
            log "Synthesized: #{email}"
            return success(email, "deduced")
          end
        rescue => e
          log "IdentitySynthesizer Agent failed: #{e.message}"
        end
      end

      failure
    end

    def success(email, method)
      persist_log(email, method)
      { status: "success", email: email, method: method, logs: @logs }
    end

    def failure
      persist_log(nil, "not_found")
      { status: "not_found", email: nil, logs: @logs }
    end

    def log(msg)
      @logs << { time: Time.current, msg: msg }
    end

    def persist_log(email, method)
      ReconnaissanceLog.create(
        organization_name: @org_name,
        result_email: email,
        method: method,
        logs: @logs
      )
    rescue => e
      Rails.logger.error "Failed to save Recon Log: #{e.message}"
    end
  end
end
```

---

### 6. API Interface

### New file: `app/controllers/recon_controller.rb`
```ruby
class ReconController < ApplicationController
  def create
    orchestrator = Recon::Orchestrator.new(
      params[:organization_name],
      domain: params[:domain],
      location: params[:location]
    )
    result = orchestrator.call
    
    status = result[:status] == "success" ? :ok : :not_found
    render json: result, status: status
  end
end
```

### Updated file: `config/routes.rb`
```ruby
Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  post "recon", to: "recon#create"
end
```