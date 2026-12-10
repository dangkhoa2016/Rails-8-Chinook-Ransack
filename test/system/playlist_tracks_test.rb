require "application_system_test_case"

class PlaylistTracksTest < ApplicationSystemTestCase
  test "browse playlist_tracks and open an existing record" do
    assert_workspace_resource playlist_tracks(:pt_enter_sandman)
  end
end
