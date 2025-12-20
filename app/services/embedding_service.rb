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
