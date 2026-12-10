require "application_system_test_case"

class PlaylistsTest < ApplicationSystemTestCase
  test "browse playlists and open an existing record" do
    assert_workspace_resource playlists(:rock_classics)
  end
end
