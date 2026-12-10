require "application_system_test_case"

class CustomersTest < ApplicationSystemTestCase
  test "browse customers and open an existing record" do
    assert_workspace_resource customers(:john_doe)
  end
end
