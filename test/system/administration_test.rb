require "application_system_test_case"

class AdministrationTest < ApplicationSystemTestCase
  test "permission matrix filters immediately by key and restores all rows" do
    login_as users(:admin_user), scope: :user
    visit admin_permissions_path
    assert_selector "#permission-matrix tbody tr", count: Permission.count
    fill_in "permission_filter", with: "ARTISTS bulk_destroy"
    assert_selector "#permission-matrix tbody tr", count: 1
    assert_selector "#permission-matrix tbody tr code", text: "artists.bulk_destroy"
    assert_selector "[data-permission-filter-target=count]", text: "1", exact_text: true
    fill_in "permission_filter", with: "no-such-permission"
    assert_no_selector "#permission-matrix tbody tr"
    assert_selector "[data-permission-filter-target=empty]"
    click_button "Clear", exact: true
    assert_selector "#permission-matrix tbody tr", count: Permission.count
    assert_no_selector "[data-permission-filter-target=empty]"
  end

  test "administrator changes role permissions and confirms account actions" do
    login_as users(:admin_user), scope: :user
    visit admin_roles_path
    within find(".workspace-record", text: "Editor") do
      click_link "Edit"
    end
    permission = permissions(:artists_destroy)
    check "permission_#{permission.id}"
    click_button "Save"
    assert_current_path admin_roles_path
    assert roles(:editor).permissions.exists?(permission.id)

    account = users(:regular_user)
    visit edit_admin_user_path(account)
    dismiss_confirm { click_button "Lock account" }
    assert_not account.reload.access_locked?
    accept_confirm { click_button "Lock account" }
    assert_current_path admin_users_path
    assert account.reload.access_locked?
    visit edit_admin_user_path(account)
    click_button "Unlock account"
    assert_current_path admin_users_path
    assert_not account.reload.access_locked?
  end

  test "demo reset requires confirmation and preserves the current session" do
    previous = ENV["CHINOOK_DEMO_RESET"]
    ENV["CHINOOK_DEMO_RESET"] = "1"
    login_as users(:admin_user), scope: :user
    visit admin_demo_data_path
    dismiss_confirm { click_button "Reset demo data" }
    assert_current_path admin_demo_data_path
    assert_not Artist.exists?(id: 1, name: "AC/DC")
    accept_confirm { click_button "Reset demo data" }
    assert_text "Demo data restored.", wait: 30
    assert_equal 275, Artist.count
    assert_current_path admin_demo_data_path
    assert_selector "h1", text: "Reset demo data"
  ensure
    ENV["CHINOOK_DEMO_RESET"] = previous
  end
  test "viewer permission controls select groups and all editable grants" do
    login_as users(:admin_user), scope: :user
    visit admin_users_path
    assert_operator find("#q_name_or_email_cont").evaluate_script("this.getBoundingClientRect().width"), :>, 280
    visit edit_admin_role_path(roles(:user))
    group = find("[data-permission-resource='artists']")
    within group do
      check "permissions-all-artists"
      assert_equal 5, all("input[data-permission-selection-target='permission']:checked").size
      uncheck "permission_#{permissions(:artists_create).id}"
      assert find("#permissions-all-artists").evaluate_script("this.indeterminate")
    end
    check "permissions-all"
    assert_equal Permission::GRANT_KEYS.size, all("input[data-permission-selection-target='permission']:checked").size
    uncheck "permissions-all"
    assert_no_selector "input[data-permission-selection-target='permission']:checked"
    check "permissions-all-artists"
    click_button "Save"
    assert_current_path admin_roles_path
    assert_equal Permission::WRITE_KEYS.grep(/\Aartists\./).sort, roles(:user).permissions.pluck(:key).sort
  end

  test "user details and permission badges remain legible in both themes" do
    login_as users(:admin_user), scope: :user
    visit admin_users_path
    click_link users(:regular_user).display_name
    assert_current_path admin_user_path(users(:regular_user))
    assert_selector ".workspace-permission-badge", text: "Read / view"
    %w[light dark].each do |theme|
      page.execute_script("document.documentElement.dataset.bsTheme = arguments[0]", theme)
      badge = find(".workspace-permission-badge", match: :first)
      assert badge.evaluate_script("getComputedStyle(this).color !== getComputedStyle(this).backgroundColor")
    end
    click_link "Edit", match: :first
    assert_current_path edit_admin_user_path(users(:regular_user))
    assert_selector ".workspace-permission-badge"
    visit admin_permissions_path
    assert_selector ".workspace-badge-success", text: "Allowed"
    assert_selector ".workspace-badge-danger", text: "Denied"
  end

  test "user table sorting uses the catalog header styles" do
    login_as users(:admin_user), scope: :user
    visit admin_users_path
    %w[light dark].each do |theme|
      page.execute_script("document.documentElement.dataset.bsTheme = arguments[0]", theme)
      header = find("th[aria-sort='ascending'] .workspace-sort-link")
      assert_equal "none", header.evaluate_script("getComputedStyle(this).textDecorationLine")
      assert_equal "inline-flex", header.evaluate_script("getComputedStyle(this).display")
      assert_selector "th[aria-sort='ascending'] .bi-arrow-up"
    end
    find("th[aria-sort='ascending'] .workspace-sort-link").click
    assert_selector "th[aria-sort='descending'] .bi-arrow-down"
  end


  test "audit activity and user details fit desktop and narrow viewports" do
    login_as users(:admin_user), scope: :user
    account = users(:regular_user)
    AuditEvent.create!(user: account, action: "update", resource_type: "User",
      resource_id: account.id, changed_fields: ["long_field_name" * 12])
    window = current_window
    original_size = window.size
    [[1400, "en", "light", "table-row"], [1028, "vi", "dark", "grid"], [360, "vi", "light", "grid"]].each do |width, locale, theme, layout|
      window.resize_to(width, 900)
      [audit_events_path(user_id: account.id, locale: locale), admin_user_path(account, locale: locale)].each do |path|
        visit path
        page.execute_script("document.documentElement.dataset.bsTheme = arguments[0]", theme)
        assert_selector ".workspace-audit-table tbody tr"
        assert_selector ".workspace-audit-table time"
        assert_equal layout, find(".workspace-audit-table tbody tr", match: :first).evaluate_script("getComputedStyle(this).display")
        assert page.evaluate_script("document.documentElement.scrollWidth <= innerWidth")
      end
    end
  ensure
    window&.resize_to(*original_size) if original_size
  end
end
