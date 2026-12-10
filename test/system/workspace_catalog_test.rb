require "application_system_test_case"

class WorkspaceCatalogTest < ApplicationSystemTestCase
  include Warden::Test::Helpers

  teardown { Warden.test_reset! }

  test "find and filter an album and return from its track list" do
    login_as users(:regular_user), scope: :user
    visit albums_path

    within ".workspace-search" do
      fill_in "Search Albums", with: "Black Album"
      click_button "Search"
    end
    assert_selector ".workspace-filter-chip", text: "Black Album"
    assert_no_selector "html[data-turbo-preview]", visible: :all
    find(".workspace-filter-toggle").click
    assert_selector "#workspace-advanced.collapse.show"
    within "[data-field-name='artist_ids']" do
      find(".choices__input--cloned").set("Metallica")
      find(".choices__item--choice", text: "Metallica", exact_text: true).click
    end
    click_button "Apply filter"

    assert_selector ".workspace-record", count: 1
    within ".workspace-record" do
      click_link "Black Album"
    end
    assert_selector("h1", text: "Black Album")
    assert_selector(".workspace-related", text: /Enter Sandman/)
    click_link "Back to results"
    assert_field "Search Albums", with: "Black Album"
    assert_selector ".workspace-filter-chip", text: "Black Album"
    assert_no_selector "html[data-turbo-preview]", visible: :all
    find(".workspace-filter-toggle").click
    assert_selector "#workspace-advanced.collapse.show"
    assert_equal [artists(:metallica).id.to_s], find("select#artist_ids", visible: :all).value
  end

  test "mobile navigation opens the catalog and retains the table preference in the URL" do
    login_as users(:regular_user), scope: :user
    window = current_window
    original_size = window.size
    window.resize_to(360, 844)
    visit root_path

    find("button[aria-controls='workspace-navigation']").click
    within "#workspace-navigation" do
      click_link "Albums"
    end
    click_link "Table"
    assert_selector(".workspace-table")
    assert_current_path("#{albums_path}?mode=table")
  ensure
    window&.resize_to(*original_size) if original_size
  end

  test "admin creates edits and deletes an album through the workspace" do
    login_as users(:admin_user), scope: :user
    visit albums_path
    click_link "Create new"
    select "Metallica", from: "Artist"
    fill_in "Title", with: "Studio Sessions"
    click_button "Create Album"
    assert_selector("h1", text: "Studio Sessions")

    within "#workspace-record-detail" do
      click_link "Edit"
    end
    assert_equal artists(:metallica).id.to_s, find_field("Artist").value
    fill_in "Title", with: "Studio Sessions Deluxe"
    click_button "Update Album"
    assert_selector("h1", text: "Studio Sessions Deluxe")

    accept_confirm { click_link "Delete" }
    assert_selector("[role='status']", text: /successfully destroyed/)
  end

  test "admin selects records and previews deletion without changing the list" do
    login_as users(:admin_user), scope: :user
    visit albums_path(q: "Black Album")
    first("[data-workspace-selection-target='record']").check
    within ".workspace-selection" do
      assert_text "Selected 1"
      click_button "Bulk delete"
    end
    assert_text "Black Album"
    assert_button "Bulk delete"
    click_link "Back to results"
    assert_field "Search Albums", with: "Black Album"
  end

  test "admin loads bulk edit fields and sees a confirmation after saving" do
    login_as users(:admin_user), scope: :user
    visit albums_path(q: "Black Album")
    first("[data-workspace-selection-target='record']").check
    within ".workspace-selection" do
      click_button "Bulk update"
    end

    check "Title"
    click_button "Show fields"
    fill_in "Title", with: "Black Album Remastered"
    click_button "Bulk update"
    assert_selector("[role='alert']", text: /success/i)
    assert_equal "Black Album Remastered", albums(:black_album).reload.title
  end

  test "Vietnamese track table stays within a narrow viewport" do
    login_as users(:admin_user), scope: :user
    track = tracks(:enter_sandman)
    track.update!(name: "Bài hát có tên rất dài " * 5)
    attributes = track.attributes.except("id")
    Track.insert_all!(Array.new(1001) { |index| attributes.merge("name" => "Track #{index}") })
    window = current_window
    original_size = window.size
    window.resize_to(360, 844)
    visit tracks_path(locale: "vi", sort: "name", direction: "asc")
    assert_selector ".workspace-table"
    assert_selector "th[aria-sort='ascending']"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    first("[data-workspace-selection-target='record']").check
    assert_selector ".workspace-selection", text: /Đã chọn/
    assert_equal "sticky", page.evaluate_script("getComputedStyle(document.querySelector('.workspace-selection')).position")
  ensure
    window&.resize_to(*original_size) if original_size
  end

end
