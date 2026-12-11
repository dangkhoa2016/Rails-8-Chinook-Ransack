require "application_system_test_case"

class WorkspaceBulkFiltersTest < ApplicationSystemTestCase
  test "an admin can explicitly clear one field without changing another blank input" do
    login_as users(:admin_user), scope: :user
    customer = customers(:john_doe)
    original_city = customer.city
    visit customers_path(q: customer.first_name)

    first("[data-workspace-selection-target='record']").check
    within ".workspace-selection" do
      click_button "Bulk update"
    end
    check "Company"
    check "City"
    click_button "Show fields"
    check "Clear Company"
    click_button "Bulk update"

    assert_selector("[role='alert']", text: /success/i)
    assert_nil customer.reload.company
    assert_equal original_city, customer.city
  end

  test "an admin can move the filtered playlist memberships in bulk" do
    login_as users(:admin_user), scope: :user
    source = playlists(:metal_hits)
    destination = playlists(:empty_playlist)
    visit playlist_tracks_path(playlist_ids: [source.id])

    check "Select this page"
    within ".workspace-selection" do
      assert_text "Selected 2"
      click_button "Bulk update"
    end
    check "Playlist"
    click_button "Show fields"
    within "[data-bulk-field]" do
      select "Empty Playlist", from: "Playlist"
    end
    click_button "Bulk update"

    assert_selector("[role='alert']", text: /success/i)
    assert_equal 0, source.playlist_tracks.count
    assert_equal 2, destination.playlist_tracks.count
  end

  test "an invoice total filter submits decimal bounds from the advanced form" do
    login_as users(:regular_user), scope: :user
    invoice = invoices(:invoice_one)
    invoice.update!(total: "1.50")
    visit invoices_path(total_between: "0,9")

    find(".workspace-filter-toggle").click
    assert_selector "#workspace-advanced.offcanvas.show:not(.showing)"
    within "#workspace-advanced" do
      fill_in "total_between_from", with: "1.49"
      fill_in "total_between_to", with: "1.51"
      assert_field "total_between_from", with: "1.49"
      assert_field "total_between_to", with: "1.51"
      click_button "Apply filter"
    end

    assert_current_path(invoices_path(total_between: "1.49,1.51"))
    assert_selector(".workspace-table tbody tr", count: 1)
    assert_selector(".workspace-table tbody tr", text: "$1.50")
  end
end
