require "application_system_test_case"

class AlbumsTest < ApplicationSystemTestCase
  test "browse albums and open an existing record" do
    assert_workspace_resource albums(:black_album)
  end
end
