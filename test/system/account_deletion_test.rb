require "application_system_test_case"

class AccountDeletionTest < ApplicationSystemTestCase
  test "account deletion requires explicit confirmation" do
    account = users(:admin_user)
    User.create!(name: "Backup administrator", email: "backup@example.test", role: "admin", password: "test-password")
    login_as account, scope: :user
    visit edit_user_registration_path

    dismiss_confirm("Are you sure you want to delete your account? This cannot be undone.") do
      click_button "Delete my account"
    end
    assert_selector "h1", text: "Edit Profile"
    assert User.exists?(account.id)

    accept_confirm("Are you sure you want to delete your account? This cannot be undone.") do
      click_button "Delete my account"
    end
    assert_current_path new_user_session_path, ignore_query: true
    assert_not User.exists?(account.id)
  end
end
