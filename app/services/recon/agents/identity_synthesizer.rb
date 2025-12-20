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
        response = @llm.chat(messages: [ { role: "system", content: prompt } ], json_mode: true)
        JSON.parse(response)["email"] rescue nil
      end
    end
  end
end
