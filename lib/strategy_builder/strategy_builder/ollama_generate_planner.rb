# frozen_string_literal: true

module StrategyBuilder
  # Wraps ollama-client's Ollama::Agent::Planner when present (0.2.x). For ollama-client 1.x,
  # that namespace was removed; this class mirrors Planner#run using Ollama::Client#generate.
  class OllamaGeneratePlanner
    ANY_JSON_SCHEMA = {
      "anyOf" => [
        { "type" => "object", "additionalProperties" => true },
        { "type" => "array" },
        { "type" => "string" },
        { "type" => "number" },
        { "type" => "integer" },
        { "type" => "boolean" },
        { "type" => "null" }
      ]
    }.freeze

    def self.build(client)
      return Ollama::Agent::Planner.new(client) if defined?(Ollama::Agent::Planner)

      new(client)
    end

    def initialize(client)
      @client = client
    end

    # Same contract as Ollama::Agent::Planner#run (ollama-client 0.2.x).
    def run(prompt:, context: nil, schema: nil, system_prompt: nil)
      effective_system = system_prompt
      full_prompt = prompt.to_s
      if effective_system && !effective_system.to_s.strip.empty?
        full_prompt = "#{effective_system}\n\n#{full_prompt}"
      end

      if context && !context.empty?
        full_prompt = "#{full_prompt}\n\nContext (JSON):\n#{JSON.pretty_generate(context)}"
      end

      max_attempts = 5
      attempts = 0
      model_name = @client.respond_to?(:config) ? @client.config.model : "unknown"

      begin
        attempts += 1
        StrategyBuilder.logger.info { "Ollama: Sending generate request to model '#{model_name}' (attempt #{attempts}/#{max_attempts}, prompt: #{full_prompt.size} chars)..." }
        start_time = Time.now
        
        res = @client.generate(
          prompt: full_prompt,
          schema: schema.nil? ? ANY_JSON_SCHEMA : schema,
          strict: true
        )
        
        elapsed = (Time.now - start_time).round(2)
        StrategyBuilder.logger.info { "Ollama: Received response from model '#{model_name}' in #{elapsed}s." }
        res
      rescue Ollama::Error, Timeout::Error => e
        raise e if e.is_a?(Ollama::NotFoundError)

        if attempts < max_attempts
          sleep_sec = [0.5 * (2**(attempts - 1)), 10.0].min
          StrategyBuilder.logger.warn { "Ollama: Request failed (#{e.class}: #{e.message}). Retrying in #{sleep_sec}s (attempt #{attempts}/#{max_attempts})..." }
          sleep(sleep_sec)
          retry
        else
          raise e
        end
      end
    end
  end
end
