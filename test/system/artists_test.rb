require "application_system_test_case"

class ArtistsTest < ApplicationSystemTestCase
  test "browse artists and open an existing record" do
    assert_workspace_resource artists(:metallica)
  end
end
