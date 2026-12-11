require "test_helper"

class RoleTest < ActiveSupport::TestCase
  test "default access and protection" do
    assert roles(:admin).allows?("demo_data.reset")
    assert roles(:user).allows?("albums.read")
    assert_not roles(:user).allows?("albums.update")
    assert roles(:editor).allows?("albums.bulk_update")
    assert_not roles(:editor).allows?("albums.bulk_destroy")
    assert_not roles(:admin).allows?("unknown")
    assert_not roles(:editor).update(key: "changed")
    assert_not roles(:editor).destroy
    assert RolePermission.new(role: roles(:user), permission: permissions(:albums_update)).valid?
    assert_not RolePermission.new(role: roles(:admin), permission: permissions(:albums_update)).valid?
    assert_not RolePermission.new(role: roles(:editor), permission: permissions(:users_manage)).valid?
    assert_not users(:admin_user).has_permission?("unknown")
    assert_not users(:regular_user).has_permission?("albums.update")
  end

  test "defaults installation is idempotent and preserves editor grants" do
    roles(:editor).permissions.clear
    assert_no_difference("Role.count") { Role.install_defaults! }
    assert_empty roles(:editor).reload.permissions
    roles(:editor).delete
    Role.install_defaults!
    assert_equal Permission.editor_keys.sort, Role.find_by!(key: "editor").permissions.pluck(:key).sort
  end
  test "defaults installation preserves configured viewer grants" do
    viewer = roles(:user)
    viewer.permissions << permissions(:albums_update)
    Role.install_defaults!
    assert_equal ["albums.update"], viewer.reload.permissions.pluck(:key)
    assert viewer.allows?("albums.update")
    assert_not viewer.allows?("users.manage")
  end

end
