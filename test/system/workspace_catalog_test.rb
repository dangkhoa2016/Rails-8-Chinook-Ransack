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

  test "mobile header moves controls to a second row without wrapping the brand" do
    window = current_window
    original_size = window.size
    login_as users(:admin_user), scope: :user
    [320, 338, 360, 390, 414, 479, 480, 575, 768, 1400].each do |width|
      window.resize_to(width, 900)
      %w[en vi].each do |locale|
        %w[light dark].each do |theme|
          visit root_path(locale: locale)
          page.execute_script("document.documentElement.dataset.bsTheme = arguments[0]", theme)
          assert_selector ".workspace-brand", text: "Chinook Management"
          assert_selector ".workspace-language-menu button[aria-label]"
          assert_selector ".workspace-user-menu button[aria-label]"
          assert page.evaluate_script(<<~JS), "#{width}px / #{locale} / #{theme}"
            (() => {
              const header = document.querySelector('.workspace-header')
              const label = header.querySelector('.workspace-brand .lh-sm')
              const range = document.createRange()
              range.selectNodeContents(label)
              const text = range.getBoundingClientRect()
              const tools = header.lastElementChild.getBoundingClientRect()
              const brand = header.firstElementChild.getBoundingClientRect()
              const narrow = matchMedia("(max-width: 479.98px)").matches
              const placement = narrow ? tools.top >= brand.bottom && text.right <= brand.right : text.right <= tools.left
              return range.getClientRects().length === 1 &&
                text.width > 0 && text.left >= 0 && placement &&
                tools.right <= innerWidth &&
                document.documentElement.scrollWidth <= innerWidth
            })()
          JS
        end
      end
    end
    window.resize_to(360, 844)
    visit root_path(locale: "vi")
    find("button[aria-controls='workspace-navigation']").click
    assert_selector "#workspace-navigation.show"
    find("#workspace-navigation .btn-close").click
    find(".workspace-language-menu button").click
    assert_selector ".workspace-language-menu .dropdown-menu.show"
    click_link "English"
    assert_selector "html[lang='en']", visible: :all
    find(".workspace-user-menu > button").click
    assert_selector ".workspace-user-menu .dropdown-menu.show"
    find(".workspace-user-menu > button").click
    visit tracks_path(locale: "en", mode: "table")
    first("[data-workspace-selection-target='record']").check
    assert_selector ".workspace-selection"
    assert page.evaluate_script(<<~JS)
      (() => {
        const header = document.querySelector('.workspace-header')
        const selection = document.querySelector('.workspace-selection')
        return parseFloat(getComputedStyle(selection).top) >= header.getBoundingClientRect().height
      })()
    JS
    logout(:user)
    [320, 338, 360, 390, 414, 480].each do |width|
      window.resize_to(width, 900)
      %w[en vi].each do |locale|
        visit new_user_session_path(locale: locale)
        assert_selector ".workspace-sign-in[aria-label]"
        assert page.evaluate_script(<<~JS), "guest #{width}px / #{locale}"
          (() => {
            const header = document.querySelector('.workspace-header')
            const range = document.createRange()
            range.selectNodeContents(header.querySelector('.workspace-brand .lh-sm'))
            const brand = header.firstElementChild.getBoundingClientRect()
            const tools = header.lastElementChild.getBoundingClientRect()
            const text = range.getBoundingClientRect()
            const narrow = matchMedia("(max-width: 479.98px)").matches
            const placement = narrow ? tools.top >= brand.bottom && text.right <= brand.right : text.right <= tools.left
            return range.getClientRects().length === 1 && placement &&
              document.documentElement.scrollWidth <= innerWidth
          })()
        JS
      end
    end
  ensure
    window&.resize_to(*original_size) if original_size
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
