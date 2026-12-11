require "application_system_test_case"

class WorkspaceFilterPanelTest < ApplicationSystemTestCase
  test "remote labels render as text and searches preserve punctuation and page preference" do
    genre = Genre.create!(name: "R&B/Soul + <Text>")
    login_as users(:regular_user), scope: :user
    visit tracks_path(per_page: 50)
    find(".workspace-filter-toggle").click
    assert_selector "#workspace-advanced.offcanvas.show"

    within "#workspace-advanced .workspace-filter-picker > div:first-child" do
      find(".choices__input--cloned").click
      find(".choices__input--cloned").set("By genres")
      find(".choices__list--dropdown.is-active .choices__item--choice", text: "By genres", exact_text: true).click
      click_button I18n.t("actions.add_selected", locale: :en)
    end

    within "[data-field-name='genre_ids'] details[open] [data-controller='choices-remote-data']" do
      assert_selector "select#genre_ids", visible: :all
      find(".choices__input--cloned").click
      dropdown_choice = ".choices__list--dropdown.is-active .choices__item--choice[data-choice-selectable]"
      assert_selector dropdown_choice, text: genres(:rock).name, exact_text: true
      find(".choices__input--cloned").set("R&B/Soul +")
      assert_selector dropdown_choice, count: 1
      choice = find(dropdown_choice, text: genre.name, exact_text: true)
      assert_empty choice.all("text", visible: :all)
      choice.click
      assert_equal [genre.id.to_s], find("select#genre_ids", visible: :all).value
      find(".choices__button").click
      assert_empty find("select#genre_ids", visible: :all).value
    end

    visit tracks_path
    assert_equal "50", find("#workspace-per-page", visible: :all).value
  end

  test "manual filters load using the Rails filter endpoint" do
    login_as users(:regular_user), scope: :user
    visit artists_path
    find(".workspace-filter-toggle").click
    assert_selector "#workspace-advanced.show"

    within "#workspace-advanced" do
      within ".workspace-filter-picker > div:first-child" do
        find(".choices__input--cloned").click
        find(".choices__input--cloned").set("Has albums")
        find(".choices__list--dropdown.is-active .choices__item--choice", text: "Has albums", exact_text: true).click
        click_button I18n.t("actions.add_selected", locale: :en)
      end

      assert_selector "[data-field-name='has_albums'] details[open]"
      within "[data-field-name='has_albums']" do
        find(".choices").click
        find(".choices__item--choice", text: "No", exact_text: true).click
        assert_selector "summary", text: "No"
      end
      click_button "Collapse all"
      assert_selector "[data-field-name='has_albums'] details:not([open])"
      click_button "Apply filter"
    end

    assert_selector ".workspace-filter-chip", text: "Has albums"
    assert_selector ".workspace-results", text: "Unknown Artist"
    assert_no_selector ".workspace-results", text: "Metallica"
  end

  test "template filters start collapsed and retain their values when expanded" do
    login_as users(:regular_user), scope: :user
    visit artists_path

    find(".workspace-filter-toggle").click
    assert_selector "#workspace-advanced.show"
    within "#workspace-advanced" do
      within ".template-filters" do
        find(".choices").click
        find(".choices__item--choice", text: "Created at this month and updated at this week", exact_text: true).click
      end

      assert_selector "[data-field-name='created_at_between'] details:not([open])"
      assert_selector "[data-field-name='updated_at_between'] details:not([open])"
      click_button "Expand all"
      assert_selector "[data-field-name='created_at_between'] details[open]"
      initial = find_field("created_at_between_from").value
      assert_not_empty initial
      click_button "Collapse all"
      assert_selector "[data-field-name='created_at_between'] details:not([open])"
      click_button "Expand all"
      assert_equal initial, find_field("created_at_between_from").value
      click_button "Collapse all"
      click_button "Apply filter"
    end

    assert_selector ".workspace-filter-chip", text: /Created at/
    assert_selector ".workspace-filter-chip", text: /Updated at/
    assert_no_selector ".offcanvas-backdrop", visible: :all
  end
  test "filter chips edit the matching condition and only the remove link clears it" do
    login_as users(:regular_user), scope: :user
    query = { has_albums: "false", q: "Unknown", mode: "table", sort: "name", direction: "asc", locale: "en" }
    visit artists_path(query)
    original_path = current_url

    find(".workspace-filter-toggle").click
    assert_selector "#workspace-advanced.show"
    within "#workspace-advanced" do
      click_button "Collapse all"
      assert_selector "[data-field-name='has_albums'] details:not([open])"
      find(".offcanvas-header .btn-close").click
    end
    assert_no_selector "#workspace-advanced.show"

    find(%q[button[aria-label="Edit filter: Has albums"]]).click
    assert_selector "#workspace-advanced.show"
    assert_selector "[data-field-name='has_albums'] details[open]"
    assert_selector "[data-field-name='has_albums'] .animated-border"
    assert_selector "[data-field-name='has_albums'] summary:focus", text: "No"
    assert_equal original_path, current_url
    within "#workspace-advanced" do
      find(".offcanvas-header .btn-close").click
    end
    assert_no_selector "#workspace-advanced.show"
    assert_no_selector ".offcanvas-backdrop", visible: :all

    find(%q[a[aria-label="Remove: Has albums"]]).click
    assert_no_selector ".workspace-filter-chip", text: "Has albums"
    assert_selector ".workspace-filter-chip", text: "Unknown"
    assert_equal query.except(:has_albums).stringify_keys, Rack::Utils.parse_nested_query(URI.parse(current_url).query)
    assert_no_selector "#workspace-advanced.show"
  end

  test "the search chip focuses the search field instead of opening an unrelated filter" do
    login_as users(:regular_user), scope: :user
    visit artists_path(q: "Metallica")
    original_path = current_url
    find(%q[button[aria-label="Edit filter: Metallica"]]).click
    assert_selector ".workspace-search input[type='search']:focus"
    assert_equal original_path, current_url
    assert_no_selector "#workspace-advanced.show"
    find(%q[a[aria-label="Remove: Metallica"]]).click
    assert_no_selector ".workspace-filter-chip", text: "Metallica"
    assert_field "Search Artists", with: ""
  end

end
