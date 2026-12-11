require "test_helper"

class SessionSecurityTest < ActionDispatch::IntegrationTest
  test "existing HTTP sessions do not survive a role change and reversal" do
    account = users(:regular_user)
    sign_in_regular_user
    get albums_path
    assert_response :success
    account.update!(role: "editor")
    account.update!(role: "user")
    get albums_path
    assert_redirected_to new_user_session_path
    sign_in_regular_user
    get albums_path
    assert_response :success
  end

  test "failed sign in locks the administrator without reviving the old session after expiry" do
    admin = users(:admin_user)
    sign_in_admin
    get albums_path
    assert_response :success
    attacker = open_session
    User.maximum_attempts.times do
      attacker.post user_session_path, params: { user: { email: admin.email, password: "not-the-password" } }
    end
    assert admin.reload.access_locked?
    assert admin.last_active_administrator?
    assert_equal User.maximum_attempts, admin.failed_attempts
    get albums_path
    assert_redirected_to new_user_session_path
    travel User.unlock_in + 1.second do
      assert_not admin.reload.access_locked?
      sign_in_admin
      get albums_path
      assert_response :success
      assert_nil admin.reload.locked_at
      assert_equal 0, admin.failed_attempts
    end
  end
end
