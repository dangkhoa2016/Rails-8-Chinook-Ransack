require "test_helper"

class ReportPolicyTest < ActiveSupport::TestCase
  test "report access is opt in and export is separate" do
    viewer = users(:regular_user)
    role = roles(:user)
    assert_not ReportPolicy.new(viewer, :sales).show?
    role.permissions << permissions(:reports_sales)
    assert ReportPolicy.new(viewer.reload, :sales).show?
    assert_not ReportPolicy.new(viewer, :sales).export?
    role.permissions << permissions(:reports_export)
    assert ReportPolicy.new(viewer.reload, :sales).export?
    assert_not ReportPolicy.new(viewer, :customers).export?
    assert_not ReportPolicy.new(viewer, :administration).show?
    assert_not RolePermission.new(role: role, permission: permissions(:reports_administration)).valid?
  end

  test "administrator may access all reports and export but not unknown reports" do
    admin = users(:admin_user)
    (ReportPolicy::SOURCES.keys + [:administration]).each do |report|
      assert ReportPolicy.new(admin, report).show?
      assert ReportPolicy.new(admin, report).export?
    end
    assert_not ReportPolicy.new(admin, :unknown).show?
  end
end
