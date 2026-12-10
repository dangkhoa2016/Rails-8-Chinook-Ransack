require "application_system_test_case"

class GenresTest < ApplicationSystemTestCase
  test "browse genres and open an existing record" do
    assert_workspace_resource genres(:rock)
  end
end
