require "test_helper"

class AccountRegistrationTest < ActionDispatch::IntegrationTest
  test "registration saves the provided display name and keeps the account read-only" do
    assert_difference("User.count", 1) do
      post user_registration_path, params: { user: {
        name: "Catalog Listener",
        email: "listener@example.com",
        password: "example-password",
        password_confirmation: "example-password",
        role: "admin"
      } }
    end

    assert_response :redirect
    account = User.find_by!(email: "listener@example.com")
    assert_equal "Catalog Listener", account.name
    assert_not account.admin?
  end

  test "account updates allow a name change with the current password" do
    sign_in_regular_user
    account = users(:regular_user)

    patch user_registration_path, params: { user: { name: "Updated Listener", current_password: "password123" } }

    assert_response :redirect
    assert_equal "Updated Listener", account.reload.name
  end
  test "invalid registration shows a concise accessible error summary" do
    assert_no_difference("User.count") do
      post user_registration_path, params: { user: {
        name: "Catalog Listener",
        email: "listener@example.com",
        password: "example-password",
        password_confirmation: "different-password"
      } }
    end
    assert_response :unprocessable_entity
    assert_select "#error_explanation.text-danger[role=alert] p", text: "Please correct the following:"
    assert_select "#error_explanation li", text: /Password confirmation.*match/i
    assert_select "#error_explanation h2", count: 0
    assert_select "input[name='user[email]'][value='listener@example.com']"
    assert_select "input[type=password][value]", count: 0
  end

  test "registration disabled rejects direct requests and hides the sign-up link" do
    previous = ENV["CHINOOK_ALLOW_REGISTRATION"]
    ENV["CHINOOK_ALLOW_REGISTRATION"] = "0"
    get new_user_session_path
    assert_response :success
    assert_select "a[href=?]", new_user_registration_path, count: 0
    get new_user_registration_path
    assert_response :forbidden
    assert_no_difference("User.count") do
      post user_registration_path, params: { user: {
        name: "Blocked", email: "blocked@example.invalid",
        password: "example-password", password_confirmation: "example-password"
      } }
    end
    assert_response :forbidden
  ensure
    ENV["CHINOOK_ALLOW_REGISTRATION"] = previous
  end

  test "authentication write rate limit returns 429 without creating accounts" do
    previous = ENV["CHINOOK_RATE_LIMIT_TEST"]
    ENV["CHINOOK_RATE_LIMIT_TEST"] = "1"
    ApplicationController::RATE_LIMIT_STORE.clear
    assert_no_difference("User.count") do
      20.times do
        post user_session_path, params: { user: { email: "missing@example.invalid", password: "invalid-password" } }
        assert_not_equal 429, response.status
      end
      post user_session_path, params: { user: { email: "missing@example.invalid", password: "invalid-password" } }
      assert_response :too_many_requests
    end
  ensure
    ApplicationController::RATE_LIMIT_STORE.clear
    ENV["CHINOOK_RATE_LIMIT_TEST"] = previous
  end

  test "security headers include nonce-backed scripts and restrictive browser permissions" do
    get new_user_session_path
    assert_response :success
    policy = response.headers.fetch("Content-Security-Policy")
    assert_match(/script-src 'self' 'nonce-[^']+'/, policy)
    assert_includes policy, "object-src 'none'"
    if ENV["CHINOOK_IFRAME_ENABLED"] == "1"
      origins = ENV.fetch("CHINOOK_FRAME_ANCESTORS").split(",").map(&:strip).uniq
      assert_includes policy, "frame-ancestors #{origins.join(" ")}"
      assert_nil response.headers["X-Frame-Options"]
    else
      assert_includes policy, "frame-ancestors 'none'"
    end
    assert_select "meta[name=csp-nonce]", count: 0
    get new_user_session_path
    assert_equal policy, response.headers.fetch("Content-Security-Policy")
    assert_includes response.headers.fetch("Permissions-Policy"), "camera=()"
  end

  test "workspace exports are limited separately from ordinary navigation" do
    previous = ENV["CHINOOK_RATE_LIMIT_TEST"]
    ENV["CHINOOK_RATE_LIMIT_TEST"] = "1"
    ApplicationController::RATE_LIMIT_STORE.clear
    sign_in_regular_user
    10.times do
      get tracks_path, params: { export: "1" }
      assert_not_equal 429, response.status
    end
    get tracks_path, params: { export: "1" }
    assert_response :too_many_requests
    get tracks_path
    assert_response :success

    key = "rate-limit:workspace:requests:#{users(:regular_user).id}"
    ApplicationController::RATE_LIMIT_STORE.write(key, 300, expires_in: 1.minute)
    get tracks_path
    assert_response :too_many_requests
  ensure
    ApplicationController::RATE_LIMIT_STORE.clear
    ENV["CHINOOK_RATE_LIMIT_TEST"] = previous
  end

end
