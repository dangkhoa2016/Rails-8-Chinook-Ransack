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
    assert_selector "#workspace-advanced.offcanvas.show"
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
    assert_selector "#workspace-advanced.offcanvas.show"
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
          assert_selector ".workspace-brand", text: "Rails 8 Chinook Ransack"
          assert_selector ".workspace-language-menu button[aria-label]"
          assert_selector ".workspace-user-menu button[aria-label]"
          assert_header_layout(width, "#{locale} / #{theme}")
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
    login_as users(:regular_user), scope: :user
    [320, 480, 1400].each do |width|
      window.resize_to(width, 900)
      %w[en vi].each do |locale|
        %w[light dark].each do |theme|
          visit root_path(locale: locale)
          page.execute_script("document.documentElement.dataset.bsTheme = arguments[0]", theme)
          assert_selector ".workspace-brand", text: "Rails 8 Chinook Ransack"
          assert_selector ".workspace-language-menu button[aria-label]"
          assert_selector ".workspace-user-menu button[aria-label]"
          assert_header_layout(width, "viewer / #{locale} / #{theme}")
        end
      end
    end
    logout(:user)
    [320, 338, 360, 390, 414, 480].each do |width|
      window.resize_to(width, 900)
      %w[en vi].each do |locale|
        visit new_user_session_path(locale: locale)
        assert_selector ".workspace-sign-in[aria-label]"
        assert_header_layout(width, "guest / #{locale}")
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

  test "removing a saved view requires confirmation in both locales" do
    user = users(:regular_user)
    login_as user, scope: :user

    %w[en vi].each do |locale|
      view = user.saved_views.create!(name: "My albums", resource: "albums", query_string: "q=Black")
      visit albums_path(locale: locale)
      find("button[aria-controls='workspace-view-settings']").click
      assert_selector "#workspace-view-settings.show"
      message = I18n.t("workspace.remove_view_confirm", locale: locale, name: view.name)
      button = I18n.t("actions.remove", locale: locale)

      within ".workspace-saved-views" do
        dismiss_confirm(message) { click_button button }
        assert_link view.name
        assert SavedView.exists?(view.id)
        accept_confirm(message) { click_button button }
      end
      assert_no_selector "#workspace-view-settings.show"
      assert_not SavedView.exists?(view.id)
    end
  end

  test "admin selects records and previews deletion without changing the list" do
    login_as users(:admin_user), scope: :user
    visit albums_path(q: "Black Album")
    first("[data-workspace-selection-target='record']").check
    within ".workspace-selection" do
      assert_text "Selected 1"
      click_button "Bulk actions"
    end
    within("#workspace-bulk-actions") { click_button "Bulk delete" }
    assert_selector "#workspace-bulk-modal.show"
    assert_current_path albums_path(q: "Black Album")
    within "#workspace-bulk-modal" do
      assert_text "Black Album"
      assert_text "Related records detected"
      assert_selector "input[type=submit][disabled]", count: 1
      assert_match(/\ADelete \d+ records\z/, find("input[type=submit][disabled]").value)
      within(".modal-body") { click_button "Close", exact: true }
    end
    assert_no_selector "#workspace-bulk-modal.show"
    assert_current_path albums_path(q: "Black Album")
    assert Album.exists?(albums(:black_album).id)
    assert_field "Search Albums", with: "Black Album"
  end

  test "admin loads bulk edit fields and sees a confirmation after saving" do
    login_as users(:admin_user), scope: :user
    visit albums_path(q: "Black Album")
    first("[data-workspace-selection-target='record']").check
    within ".workspace-selection" do
      click_button "Bulk actions"
    end
    within("#workspace-bulk-actions") { click_button "Bulk update" }

    assert_selector "#workspace-bulk-modal.show"
    assert_current_path albums_path(q: "Black Album")
    within "#workspace-bulk-modal" do
      check "Title"
      click_button "Show fields"
      fill_in "Title", with: "Black Album Remastered"
      click_button "Bulk update"
    end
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
    assert_selector ".workspace-table td[data-column='album'][data-label]", visible: true
    assert_equal "grid", page.evaluate_script("getComputedStyle(document.querySelector('.workspace-table tbody tr')).display")
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    first("[data-workspace-selection-target='record']").check
    assert_selector ".workspace-selection", text: /Đã chọn/
    assert_equal "sticky", page.evaluate_script("getComputedStyle(document.querySelector('.workspace-selection')).position")
  ensure
    window&.resize_to(*original_size) if original_size
  end

  test "theme preference persists across navigation and reload" do
    login_as users(:regular_user), scope: :user
    visit root_path(locale: "en")
    assert_selector "html[data-bs-theme='light']", visible: :all
    find(".workspace-theme-toggle").click
    assert_selector "html[data-bs-theme='dark']", visible: :all
    assert_selector ".workspace-theme-toggle[aria-pressed='true']"

    within "#workspace-navigation" do
      click_link "Albums"
    end
    assert_selector "html[data-bs-theme='dark']", visible: :all
    assert_selector ".workspace-record"
    refresh
    assert_selector "html[data-bs-theme='dark']", visible: :all
    find(".workspace-theme-toggle").click
    assert_selector "html[data-bs-theme='light']", visible: :all
    assert_selector ".workspace-theme-toggle[aria-pressed='false']"
  ensure
    page.execute_script("localStorage.removeItem('chinook-theme')") if page
  end

  test "view settings retain filters and close cleanly on Turbo navigation" do
    login_as users(:regular_user), scope: :user
    visit albums_path(q: "Black Album")
    assert_no_selector "#workspace-bulk-actions", visible: :all
    find("[aria-controls='workspace-view-settings']").click
    assert_selector "#workspace-view-settings.show"
    within "#workspace-view-settings" do
      select "Table", from: "Display mode"
      select "Title", from: "Sort by"
      select "Sort ascending", from: "Sort direction"
      select "10", from: "Items per page"
      click_button "Apply settings"
    end
    assert_selector ".workspace-table"
    assert_field "Search Albums", with: "Black Album"
    assert_selector "th[aria-sort='ascending']"
    assert_no_selector ".offcanvas-backdrop", visible: :all
    assert_equal "", page.evaluate_script("document.body.style.overflow")
    find("[aria-controls='workspace-view-settings']").click
    assert_selector "#workspace-view-settings.show"
    find("#workspace-view-settings").send_keys(:escape)
    assert_no_selector "#workspace-view-settings.show"
    assert_no_selector ".offcanvas-backdrop", visible: :all
    assert_equal true, page.evaluate_script("document.activeElement.matches('[aria-controls=workspace-view-settings]')")
  end

  test "language menu preserves the current query on a narrow viewport" do
    login_as users(:regular_user), scope: :user
    window = current_window
    original_size = window.size
    window.resize_to(360, 844)
    visit albums_path(locale: "en", q: "Black Album", mode: "table")
    find(".workspace-language-menu button").click
    within ".workspace-language-menu" do
      assert_selector "a.dropdown-item", count: 2
      assert_selector "a[aria-current='true']", text: "English"
      click_link "Tiếng Việt"
    end
    assert_selector "html[lang='vi']", visible: :all
    assert_selector ".workspace-filter-chip", text: "Black Album"
    assert_selector ".workspace-table"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
    find(".workspace-language-menu button").click
    within ".workspace-language-menu" do
      assert_selector "a[aria-current='true']", text: "Tiếng Việt"
      click_link "English"
    end
    assert_selector "html[lang='en']", visible: :all
    assert_field "Search Albums", with: "Black Album"
  ensure
    window&.resize_to(*original_size) if original_size
  end

  private

  def assert_header_layout(width, context)
    layout = page.evaluate_async_script(<<~JS)
      const done = arguments[arguments.length - 1]
      document.fonts.ready.then(() => requestAnimationFrame(() => requestAnimationFrame(() => {
        const header = document.querySelector('.workspace-header')
        const label = header.querySelector('.workspace-brand .lh-sm')
        const range = document.createRange()
        range.selectNodeContents(label)
        const text = range.getBoundingClientRect()
        const tools = header.lastElementChild.getBoundingClientRect()
        const brand = header.firstElementChild.getBoundingClientRect()
        const narrow = matchMedia("(max-width: 479.98px)").matches
        const placement = narrow ? tools.top >= brand.bottom && text.right <= brand.right : text.right <= tools.left
        done({
          viewport: innerWidth, outerWidth: outerWidth,
          scrollWidth: document.documentElement.scrollWidth,
          lineCount: range.getClientRects().length,
          textWidth: text.width, textLeft: text.left, textRight: text.right,
          brandRight: brand.right, brandBottom: brand.bottom,
          toolsLeft: tools.left, toolsRight: tools.right, toolsTop: tools.top,
          font: getComputedStyle(label).fontFamily,
          fontSize: getComputedStyle(label).fontSize,
          placement: placement,
          valid: range.getClientRects().length === 1 &&
            text.width > 0 && text.left >= 0 && placement &&
            tools.right <= innerWidth &&
            document.documentElement.scrollWidth <= innerWidth
        })
      })))
    JS
    assert_equal width, layout.fetch("viewport"), "#{width}px / #{context}: #{layout.inspect}"
    assert layout.fetch("valid"), "#{width}px / #{context}: #{layout.inspect}"
  end

end
