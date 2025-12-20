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
        rag = RagSearchService.new(query, search_provider_classes: [WebSearchService, GoogleCustomSearchService], shared_context: @context)
        context, _ = rag.search_and_synthesize
        return nil if context.blank?

        prompt = "Identify the CEO or President of #{@org_name}. Return JSON: { \"name\": \"Full Name\", \"title\": \"Title\" }."

        response = @llm.chat(messages: [ { role: "system", content: prompt }, { role: "user", content: context } ], json_mode: true)
        begin
          data = JSON.parse(response)
          data["name"] ? data.symbolize_keys : nil
        rescue JSON::ParserError
          nil
        end
      end
    end
  end
end
