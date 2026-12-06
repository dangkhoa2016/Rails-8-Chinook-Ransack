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

end
