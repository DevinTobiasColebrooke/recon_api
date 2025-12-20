class ReconController < ApplicationController
  def create
    # Allow 'query' or fall back to 'organization_name' for backward compatibility
    goal = params[:query] || params[:organization_name]

    if goal.blank?
      render json: { error: "Missing 'query' parameter" }, status: :bad_request
      return
    end

    # Append context if provided
    goal += " located in #{params[:location]}" if params[:location].present?
    goal += " domain: #{params[:domain]}" if params[:domain].present?

    orchestrator = Recon::AutonomousOrchestrator.new(goal)
    result = orchestrator.call

    status = result[:status] == "success" ? :ok : :unprocessable_entity
    render json: result, status: status
  end
end
