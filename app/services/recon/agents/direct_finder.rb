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
        rag = RagSearchService.new(query, search_provider_classes: [WebSearchService, GoogleCustomSearchService], shared_context: @context)
        context, _ = rag.search_and_synthesize
        return nil if context.blank?

        prompt = "Extract the contact email for #{@org_name}. Return JSON: { \"email\": \"...\" }."

        response = @llm.chat(messages: [ { role: "system", content: prompt }, { role: "user", content: context } ], json_mode: true)
        JSON.parse(response)["email"] rescue nil
      end
    end
  end
end
