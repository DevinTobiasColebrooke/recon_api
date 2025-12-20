require "test_helper"

class LiveReconTest < ActionDispatch::IntegrationTest
  # This test performs live network requests to the LLM, search engines, and target websites.
  # For this test to pass, you must have:
  # 1. The Rails server running.
  # 2. A local LLM server accessible at the configured LLM_BASE_URL.
  # 3. A local SearXNG instance running at its configured URL.
  # 4. An active internet connection.
  #
  # This test is designed to be run manually and should be skipped in a typical CI environment.
  test "should run a live, end-to-end agent flow for a real organization" do
    skip("Skipping live E2E test. Run manually with 'rails test test/e2e/live_recon_test.rb'") if ENV["CI"]

    # Using a well-known organization to increase the likelihood of a stable result.
    organization_name = "Electronic Frontier Foundation"
    domain = "eff.org"

    # Make the API request
    post "/recon", params: { organization_name: organization_name, domain: domain }, as: :json

    # Assertions
    assert_response :success, "The API request should be successful."

    json_response = JSON.parse(response.body)
    assert_equal "success", json_response["status"], "The agent should report a 'success' status."

    found_email = json_response["email"]
    assert_not_nil found_email, "The agent should have found an email address."

    # Assert that the found email is a valid email format.
    assert_match URI::MailTo::EMAIL_REGEXP, found_email, "The found email should have a valid format."

    puts "\nLive Test Found Email: #{found_email} for #{organization_name}"
  end
end
