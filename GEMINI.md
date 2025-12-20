# Project Overview

This is a Rails 8 API project that implements an autonomous AI agent for discovering contact emails for organizations.

The core of the application is an agentic Retrieval-Augmented Generation (RAG) system. The main entry point is the `POST /recon` endpoint, which is handled by the `ReconController`. This controller initiates the `AutonomousOrchestrator`.

The `AutonomousOrchestrator` uses a large language model (LLM) via `ruby-openai` to achieve its goal. It operates in a loop, using a `ToolBelt` of available agents to find information. The agents are:
*   `DirectFinder`: Searches for direct contact emails.
*   `ExecutiveProfiler`: Finds the names of key executives (CEO, President, etc.).
*   `PatternAnalyst`: Analyzes a website to determine the company's email address format (e.g., `first.last@domain.com`).
*   `IdentitySynthesizer`: Combines a name, a format, and a domain to generate a probable email address.

The project is configured to use:

*   **Database:** PostgreSQL with the `pgvector` extension for similarity search.
*   **Web Server:** Puma
*   **Background Jobs & Caching:** The Rails 8 "solid" duo (`solid_queue`, `solid_cache`).
*   **Deployment:** Kamal
*   **Web Scraping:** `ferrum` and `nokogiri`.

## Building and Running

The project follows standard Rails conventions.

*   **Install dependencies:**
    ```bash
    bundle install
    ```

*   **Set up LLM Configuration (if not using default local LLM):**
    The `LocalLlmClient` uses environment variables for configuration:
    *   `LLM_BASE_URL`: The base URL of your local LLM instance (defaults to `http://10.0.0.202:8080`).
    *   `LLM_MODEL_NAME`: The name of the model to use (defaults to `Meta-Llama-3.1-8B-Instruct-Q8_0.guff`).
    The `API_KEY` for the `LocalLlmClient` is hardcoded as "dummy" and is not typically required for local LLMs. If you are using a remote OpenAI-compatible API that requires an API key, you would set it via the `access_token` parameter in `LocalLlmClient`'s initialization.


*   **Create and migrate the database:**
    ```bash
    rails db:create
    rails db:migrate
    ```

*   **Run the application:**
    ```bash
    rails server
    ```

*   **Run the agent:**
    Send a POST request to the `/recon` endpoint:
    ```bash
    curl -X POST -H "Content-Type: application/json" \
      -d '{"organization_name": "Example Inc", "domain": "example.com", "location": "San Francisco"}' \
      http://localhost:3000/recon
    ```

*   **Run tests:**
    ```bash
    rails test
    ```

## Development Conventions

*   **Linting:** The project uses `rubocop-rails-omakase` for linting. Run `rubocop` to check for offenses.
*   **Security:** The project uses `brakeman` for static analysis of security vulnerabilities. Run `brakeman` to scan the code.
