module Tools
  class BaseTool
    def self.definition
      {
        type: "function",
        function: {
          name: tool_name,
          description: description,
          parameters: {
            type: :object,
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
