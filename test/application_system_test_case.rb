require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  include Warden::Test::Helpers

  teardown { Warden.test_reset! }

  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1000] do |options|
    options.binary = ENV["CHROME_BIN"] if ENV["CHROME_BIN"].present?
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--no-sandbox") if Process.uid.zero?
  end

  private

  def assert_workspace_resource(record)
    login_as users(:regular_user), scope: :user
    visit polymorphic_path(record.class, mode: "table")
    assert_selector("#main-content h1")
    assert_selector(".workspace-table")
    assert_no_selector("[data-workspace-selection-target='toolbar']")
    visit polymorphic_path(record)
    assert_selector("#main-content h1", text: record.to_s)
  end
end
