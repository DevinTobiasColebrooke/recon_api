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
