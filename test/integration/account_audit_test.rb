require "test_helper"

class AccountAuditTest < ActionDispatch::IntegrationTest
  test "only successful explicit authentication creates login and logout events" do
    account = users(:regular_user)
    assert_no_difference("AuditEvent.count") do
      post user_session_path, params: { user: { email: account.email, password: "invalid-password" } }
      delete destroy_user_session_path
    end
    assert_difference("AuditEvent.count", 1) { sign_in_regular_user }
    assert_equal ["login", "User", account.id, account.id, []],
                 AuditEvent.last.attributes.values_at("action", "resource_type", "resource_id", "user_id", "changed_fields")
    assert_no_difference("AuditEvent.count") do
      get albums_path
      get albums_path, params: { page: 1 }
    end
    assert_difference("AuditEvent.count", 1) { delete destroy_user_session_path }
    assert_equal "logout", AuditEvent.last.action
    assert_equal account.id, AuditEvent.last.user_id
    assert_no_difference("AuditEvent.count") { delete destroy_user_session_path }
  end

  test "registration records only persisted accounts and profile updates record only field names" do
    assert_no_difference("AuditEvent.count") do
      post user_registration_path, params: { user: { name: "", email: "bad", password: "short" } }
    end
    assert_difference("AuditEvent.count", 1) do
      post user_registration_path, params: { user: { name: "New Listener", email: "new-listener@example.com",
        password: "example-password", password_confirmation: "example-password" } }
    end
    account = User.find_by!(email: "new-listener@example.com")
    assert_equal ["register", account.id, []], AuditEvent.last.attributes.values_at("action", "user_id", "changed_fields")
    assert_no_difference("AuditEvent.count") do
      patch user_registration_path, params: { user: { name: "Rejected", current_password: "incorrect" } }
    end
    assert_no_difference("AuditEvent.count") do
      patch user_registration_path, params: { user: { name: account.name, current_password: "example-password" } }
    end
    assert_difference("AuditEvent.count", 1) do
      patch user_registration_path, params: { user: { name: "New name", current_password: "example-password" } }
    end
    assert_equal ["update_profile", account.id, ["name"]], AuditEvent.last.attributes.values_at("action", "user_id", "changed_fields")
    assert_difference("AuditEvent.count", 1) do
      patch user_registration_path, params: { user: { password: "new-example-password",
        password_confirmation: "new-example-password", current_password: "example-password" } }
    end
    assert_equal ["password"], AuditEvent.last.changed_fields
  end
end
