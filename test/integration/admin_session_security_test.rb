require "test_helper"
require "minitest/mock"

class AdminSessionSecurityTest < ActionDispatch::IntegrationTest
  test "administrator role and lock changes revoke another account's existing HTTP sessions" do
    account = users(:regular_user)
    sign_in_admin
    other = open_session
    other.post user_session_path, params: { user: { email: account.email, password: "password123" } }
    other.get albums_path
    other.assert_response :success
    patch admin_user_path(account), params: { user: { role: "editor" } }
    assert_redirected_to admin_users_path
    patch admin_user_path(account), params: { user: { role: "user" } }
    assert_redirected_to admin_users_path
    other.get albums_path
    other.assert_redirected_to new_user_session_path
    other.post user_session_path, params: { user: { email: account.email, password: "password123" } }
    other.get albums_path
    other.assert_response :success
    patch lock_admin_user_path(account)
    assert account.reload.access_locked?
    patch unlock_admin_user_path(account)
    assert_not account.reload.access_locked?
    other.get albums_path
    other.assert_redirected_to new_user_session_path
  end

  test "stale administrator authority is rejected inside an account write transaction" do
    actor = users(:admin_user)
    users(:regular_user).update!(role: "admin")
    stale = User.find(actor.id)
    actor.update!(role: "user")
    actor.update!(role: "admin")
    controller = Admin::UsersController.new
    controller.stub(:current_user, stale) do
      User.transaction do
        assert_raises(Pundit::NotAuthorizedError) { controller.send(:refresh_administrator!) }
      end
    end
  end
end
