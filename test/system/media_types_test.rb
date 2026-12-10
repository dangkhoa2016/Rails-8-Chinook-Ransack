require "application_system_test_case"

class MediaTypesTest < ApplicationSystemTestCase
  test "browse media_types and open an existing record" do
    assert_workspace_resource media_types(:mpeg)
  end
end
