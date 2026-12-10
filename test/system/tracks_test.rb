require "application_system_test_case"

class TracksTest < ApplicationSystemTestCase
  test "browse tracks and open an existing record" do
    assert_workspace_resource tracks(:enter_sandman)
  end
end
