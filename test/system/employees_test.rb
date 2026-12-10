require "application_system_test_case"

class EmployeesTest < ApplicationSystemTestCase
  test "browse employees and open an existing record" do
    assert_workspace_resource employees(:general_manager)
  end
end
