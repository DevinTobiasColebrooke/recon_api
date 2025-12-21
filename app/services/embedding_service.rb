class EmbeddingService
  # Allow a specific URL for the embedding server, or fall back to the main LLM URL
  EMBEDDING_BASE_URL = ENV.fetch("LLM_EMBEDDING_URL", LocalLlmClient::BASE_URL).freeze

  def generate(text)
    return nil if text.blank?

    # Initialize client specifically for the embedding server
    client = OpenAI::Client.new(
      access_token: LocalLlmClient::API_KEY,
      uri_base: EMBEDDING_BASE_URL,
      request_timeout: 30
    )

    # Assumes Llama Server supports /v1/embeddings
    response = client.embeddings(
      parameters: {
        model: "nomic-embed-text-v1.5.f32.gguf", # Matches your batch file model
        input: text.slice(0, 8000)
      }
    )

    response.dig("data", 0, "embedding")
  rescue => e
    Rails.logger.error "EmbeddingService: Failed to generate embedding at #{EMBEDDING_BASE_URL}: #{e.message}"
    nil
  end
end
