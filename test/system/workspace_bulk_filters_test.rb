require "application_system_test_case"

class WorkspaceBulkFiltersTest < ApplicationSystemTestCase
  test "bulk delete previews dependent records and requires explicit confirmation" do
    login_as users(:admin_user), scope: :user
    customer = customers(:john_doe)
    visit customers_path(q: customer.first_name, mode: "table")
    first("[data-workspace-selection-target='record']").check
    within(".workspace-selection") { click_button "Bulk actions" }
    within("#workspace-bulk-actions") { click_button "Bulk delete" }
    assert_selector "#workspace-bulk-modal.show"
    within "#workspace-bulk-modal" do
      assert_text "Related records detected"
      assert_selector "tfoot td", text: "4"
      assert_button "Delete 4 records", disabled: true
      check "I understand and agree to delete the selected records and their dependent records."
      assert_button "Delete 4 records", disabled: false
      uncheck "I understand and agree to delete the selected records and their dependent records."
      assert_button "Delete 4 records", disabled: true
      check "I understand and agree to delete the selected records and their dependent records."
      click_button "Delete 4 records"
      assert_selector "[data-bulk-result-success]", text: /4/
      click_button "Close", exact: true
    end
    assert_no_selector "#workspace-bulk-modal.show"
    assert_not Customer.exists?(customer.id)
  end

  test "bulk actions has exactly one visible trigger as selection changes" do
    login_as users(:admin_user), scope: :user

    %w[table card].each do |mode|
      visit customers_path(mode: mode)
      assert_selector ".workspace-bulk-toggle", count: 1
      assert_selector ".workspace-secondary-tools .workspace-bulk-toggle"
      first("[data-workspace-selection-target='record']").check
      assert_selector ".workspace-selection .workspace-bulk-toggle"
      assert_no_selector ".workspace-secondary-tools .workspace-bulk-toggle"
      assert_selector ".workspace-bulk-toggle", count: 1
      within(".workspace-selection") { click_button "Clear selection" }
      assert_selector ".workspace-secondary-tools .workspace-bulk-toggle"
      assert_no_selector ".workspace-selection"
      assert_selector ".workspace-bulk-toggle", count: 1
      first("[data-workspace-selection-target='record']").check
      first("[data-workspace-selection-target='record']").uncheck
      assert_selector ".workspace-secondary-tools .workspace-bulk-toggle"
      assert_no_selector ".workspace-selection"
    end
  end

  test "an admin can explicitly clear one field without changing another blank input" do
    login_as users(:admin_user), scope: :user
    customer = customers(:john_doe)
    original_city = customer.city
    visit customers_path(q: customer.first_name)

    first("[data-workspace-selection-target='record']").check
    within ".workspace-selection" do
      click_button "Bulk actions"
    end
    within("#workspace-bulk-actions") { click_button "Bulk update" }
    assert_selector "#workspace-bulk-modal.show"
    within "#workspace-bulk-modal" do
      check "Company"
      check "City"
      click_button "Show fields"
      check "Clear Company"
      click_button "Bulk update"
    end

    assert_selector("[role='alert']", text: /success/i)
    assert_nil customer.reload.company
    assert_equal original_city, customer.city
  end

  test "an admin can move the filtered playlist memberships in bulk" do
    login_as users(:admin_user), scope: :user
    source = playlists(:metal_hits)
    destination = playlists(:empty_playlist)
    visit playlist_tracks_path(playlist_ids: [source.id])

    find(".workspace-secondary-tools .workspace-bulk-toggle").click
    within "#workspace-bulk-actions" do
      choose "Select this page (2 records)"
      assert_text "Selected 2"
      click_button "Bulk update"
    end
    assert_selector "#workspace-bulk-modal.show"
    within "#workspace-bulk-modal" do
      check "Playlist"
      click_button "Show fields"
      within "[data-bulk-field]" do
        select "Empty Playlist", from: "Playlist"
      end
      click_button "Bulk update"
    end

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
  test "bulk selection scopes replace earlier selections and respect the operation limit" do
    login_as users(:admin_user), scope: :user
    Artist.insert_all!(Array.new(14) { |i| { name: "Scope artist #{i}" } })
    visit artists_path(mode: "table", per_page: 10)
    find(".workspace-secondary-tools .workspace-bulk-toggle").click

    within "#workspace-bulk-actions" do
      assert_text "18 matching results across 2 page"
      assert_field "No selection", checked: true
      assert_button "Bulk delete", disabled: true
      choose "Select this page (10 records)"
      assert_text "Selected 10 / 50"
      choose "Select all matching results (18 records)"
      assert_text "Selected 18 / 50"
      assert_equal 18, find("input[name='picked_ids']", match: :first, visible: :all).value.split(",").uniq.size
      choose "Select this page (10 records)"
      assert_text "Selected 10 / 50"
      assert_equal 10, find("input[name='picked_ids']", match: :first, visible: :all).value.split(",").uniq.size
      choose "No selection"
      assert_text "Selected 0 / 50"
      assert_button "Bulk update", disabled: true
      find(".offcanvas-header .btn-close").click
    end
    assert_no_selector "#workspace-bulk-actions.show"
    first("[data-workspace-selection-target='record']").check
    within ".workspace-selection" do
      assert_text "Selected 1"
      click_button "Bulk actions"
    end
    within "#workspace-bulk-actions" do
      assert_text "Custom selection"
      assert_no_selector "input[type='radio']:checked"
      click_button "Clear selection"
      assert_field "No selection", checked: true
    end

    Artist.insert_all!(Array.new(33) { |i| { name: "Limit artist #{i}" } })
    visit artists_path(mode: "table", per_page: 10)
    find(".workspace-secondary-tools .workspace-bulk-toggle").click
    within "#workspace-bulk-actions" do
      assert_text "51 matching results"
      assert_no_field "Select all matching results (51 records)"
      assert_text "Refine your filters"
    end
  end

  test "genre bulk operations stay on the filtered catalog and refresh after success" do
    login_as users(:admin_user), scope: :user
    genre = genres(:jazz)
    visit genres_path(q: "Jazz")
    first("[data-workspace-selection-target='record']").check
    within(".workspace-selection") { click_button "Bulk actions" }
    within("#workspace-bulk-actions") { click_button "Bulk update" }
    assert_selector "#workspace-bulk-modal.show"
    assert_current_path genres_path(q: "Jazz")
    within "#workspace-bulk-modal" do
      assert_button "Show fields", disabled: true
      check "Name"
      assert_button "Show fields", disabled: false
      uncheck "Name"
      assert_button "Show fields", disabled: true
      check "Name"
      click_button "Show fields"
      assert_selector "[data-bulk-field]"
      assert_button "Show fields", disabled: false
      uncheck "Name"
      assert_button "Show fields", disabled: true
      assert_no_selector "[data-bulk-field]"
      assert_button "Bulk update", disabled: true
      check "Name"
      click_button "Show fields"
      within("[data-bulk-field]") { fill_in "Name", with: "Jazz Revised" }
      click_button "Bulk update"
      assert_selector "[role='alert']", text: /success/i
      find(".modal-header .btn-close").click
    end
    assert_no_selector "#workspace-bulk-modal.show"
    assert_selector ".workspace-record", text: "Jazz Revised"
    assert_equal "Jazz Revised", genre.reload.name
    assert_current_path genres_path(q: "Jazz")

    first("[data-workspace-selection-target='record']").check
    within(".workspace-selection") { click_button "Bulk actions" }
    within("#workspace-bulk-actions") { click_button "Bulk delete" }
    assert_selector "#workspace-bulk-modal.show"
    assert_current_path genres_path(q: "Jazz")
    within "#workspace-bulk-modal" do
      click_button "Bulk delete"
      assert_selector "[role='alert']", text: /success/i
      within(".modal-body") { click_button "Close", exact: true }
    end
    assert_current_path genres_path(q: "Jazz")
    assert_no_selector "#workspace-bulk-modal.show"
    assert_not Genre.exists?(genre.id)
  end

end
