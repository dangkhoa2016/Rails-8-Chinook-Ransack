require "test_helper"

class UserSecurityTest < ActiveSupport::TestCase
  test "last administrator cannot be demoted or destroyed with an active or expired lock" do
    admin = users(:admin_user)
    assert admin.last_active_administrator?
    admin.lock_access!(send_instructions: false)
    assert admin.reload.access_locked?
    assert admin.last_active_administrator?
    assert_not admin.update(role: "user")
    admin.reload
    assert_not admin.destroy
    travel User.unlock_in + 1.second do
      assert_not admin.reload.access_locked?
      assert admin.last_active_administrator?
      admin.role = "user"
      assert_not admin.valid?
      assert_not admin.save(validate: false)
      assert admin.reload.admin?
      assert_not admin.destroy
    end
  end

  test "another administrator is available only when unlocked or time unlocked" do
    first = users(:admin_user)
    second = users(:regular_user)
    assert_not second.last_active_administrator?
    assert_not User.new.last_active_administrator?
    second.update!(role: "admin")
    assert_not first.last_active_administrator?
    second.lock_access!(send_instructions: false)
    assert first.last_active_administrator?
    travel User.unlock_in + 1.second do
      assert_not second.reload.access_locked?
      assert_not first.last_active_administrator?
      assert first.update(role: "user")
      assert second.last_active_administrator?
    end
  end

  test "session and remember cookie cannot revive when role or lock state returns" do
    account = users(:regular_user)
    account.remember_me!
    travel 1.second do
      original_session = User.serialize_into_session(account)
      original_cookie = User.serialize_into_cookie(account)
      assert_equal account, User.serialize_from_session(*original_session)
      assert_equal account, User.serialize_from_cookie(*original_cookie)
      account.update!(name: "Updated name")
      assert_equal account, User.serialize_from_session(*original_session)
      account.update!(role: "editor")
      assert_nil User.serialize_from_session(*original_session)
      assert_nil User.serialize_from_cookie(*original_cookie)
      account.update!(role: "user")
      assert_nil User.serialize_from_session(*original_session)
      assert_nil User.serialize_from_cookie(*original_cookie)
      new_session = User.serialize_into_session(account)
      new_cookie = User.serialize_into_cookie(account)
      assert_equal account, User.serialize_from_session(*new_session)
      assert_equal account, User.serialize_from_cookie(*new_cookie)
      account.lock_access!(send_instructions: false)
      assert_nil User.serialize_from_session(*new_session)
      assert_nil User.serialize_from_cookie(*new_cookie)
      account.unlock_access!
      assert_nil User.serialize_from_session(*new_session)
      assert_nil User.serialize_from_cookie(*new_cookie)
      assert_equal account, User.serialize_from_session(*User.serialize_into_session(account))
      assert_not account.serializable_hash.key?("session_revision")
      assert_not account.serializable_hash(except: [:email]).key?("email")
    end
  end
end
