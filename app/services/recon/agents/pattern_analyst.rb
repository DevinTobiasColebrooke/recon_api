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
        rag = RagSearchService.new(query, search_provider_classes: [WebSearchService, GoogleCustomSearchService], shared_context: @context)
        context, _ = rag.search_and_synthesize
        return nil if context.blank?

        prompt = "Analyze emails in text for #{@org_name}. Return JSON: { \"domain\": \"example.com\", \"format\": \"first.last\" }."

        response = @llm.chat(messages: [ { role: "system", content: prompt }, { role: "user", content: context } ], json_mode: true)
        JSON.parse(response)["domain"] ? JSON.parse(response).symbolize_keys : nil rescue nil
      end
    end
  end
end
