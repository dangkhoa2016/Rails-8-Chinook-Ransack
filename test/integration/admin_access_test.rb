require "test_helper"

class AdminAccessTest < ActionDispatch::IntegrationTest
  test "administration create links include accessible SVG icons and localized labels" do
    sign_in_admin
    %w[en vi].each do |locale|
      [ [admin_users_path, new_admin_user_path], [admin_roles_path, new_admin_role_path] ].each do |index, destination|
        get index, params: { locale: locale }
        assert_response :success
        assert_select "a.btn-primary[href=?]", destination, count: 1 do |links|
          assert_select "svg[aria-hidden=true][focusable=false]", 1
          assert_select "svg path", 1
          assert_includes links.first.text, I18n.t("actions.create_new", locale: locale)
        end
      end
    end
  end

  test "permission matrix exposes a localized live filter without changing grants" do
    sign_in_admin
    grants = RolePermission.count
    %w[en vi].each do |locale|
      get admin_permissions_path, params: { locale: locale }
      assert_response :success
      assert_select "input[type=search][data-permission-filter-target=query][aria-controls=permission-matrix]", 1
      assert_select "tr[data-permission-filter-target=row]", Permission.count
      assert_select "tr[data-search^='artists.bulk_destroy '] code", text: "artists.bulk_destroy"
      assert_select "[data-permission-filter-target=count]", text: Permission.count.to_s
      assert_select "[data-permission-filter-target=empty][hidden]", 1
      assert_no_match(/translation missing/i, response.body)
    end
    assert_equal grants, RolePermission.count
  end

  test "regular accounts cannot access administration or grant themselves a role" do
    sign_in_regular_user
    get admin_users_path
    assert_redirected_to root_path
    get admin_roles_path
    assert_redirected_to root_path
    get admin_permissions_path
    assert_redirected_to root_path
    patch admin_user_path(users(:regular_user)), params: { user: { role: "admin" } }
    assert_redirected_to root_path
    patch user_registration_path, params: { user: { role: "admin", current_password: "password123" } }
    assert_equal "user", users(:regular_user).reload.role
  end

  test "administrator can browse administration in both locales and manage users" do
    sign_in_admin
    %w[en vi].each do |locale|
      [admin_users_path, admin_roles_path, admin_permissions_path, new_admin_user_path,
        new_admin_role_path, edit_admin_user_path(users(:regular_user)), edit_admin_role_path(roles(:editor))].each do |path|
        get path, params: { locale: locale }
        assert_response :success
        assert_no_match(/translation missing/i, response.body)
      end
    end
    get admin_users_path, params: { mode: "card", q: { name_or_email_cont: "Regular" } }
    assert_select ".workspace-record", count: 1
    get admin_users_path, params: { q: { name_or_email_cont: "Nonexistent" } }
    assert_response :success
    assert_difference("User.count") do
      post admin_users_path, params: { user: { name: "New editor", email: "editor@example.test",
        password: "test-password", password_confirmation: "test-password", role: "editor" } }
    end
    account = User.find_by!(email: "editor@example.test")
    assert_equal "editor", account.role
    patch admin_user_path(account), params: { user: { role: "user", name: "Updated editor" } }
    assert_redirected_to admin_users_path
    assert_equal "user", account.reload.role
    patch admin_user_path(account), params: { user: { role: "unknown" } }
    assert_response :unprocessable_entity
    patch lock_admin_user_path(account)
    assert account.reload.access_locked?
    patch unlock_admin_user_path(account)
    assert_not account.reload.access_locked?
    assert_difference("User.count", -1) { delete admin_user_path(account) }
    assert_equal %w[create update update update destroy], AuditEvent.where(resource_type: "User", resource_id: account.id).order(:id).pluck(:action)
  end

  test "invalid account attributes and removal of the last administrator are rejected" do
    sign_in_admin
    post admin_users_path, params: { user: { name: "", email: "", role: "unknown" } }
    assert_response :unprocessable_entity
    admin = users(:admin_user)
    patch admin_user_path(admin), params: { user: { role: "user" } }
    assert_response :unprocessable_entity
    assert admin.reload.admin?
    delete admin_user_path(admin)
    assert_redirected_to admin_users_path
    patch lock_admin_user_path(admin)
    assert_redirected_to admin_users_path
    delete user_registration_path
    assert_redirected_to edit_user_registration_path
    assert User.exists?(admin.id)
    assert_not admin.reload.access_locked?
    assert_not admin.destroy
  end

  test "role grants control specific operations and cannot be used to delegate administration" do
    sign_in_admin
    permission = permissions(:artists_bulk_destroy)
    post admin_roles_path, params: { role: { key: "curator", name: "Curator", permission_ids: [permission.id] } }
    assert_redirected_to admin_roles_path
    role = Role.find_by!(key: "curator")
    post admin_roles_path, params: { role: { key: "curator", name: "Duplicate" } }
    assert_response :unprocessable_entity
    assert_equal [permission.key], role.permissions.pluck(:key)
    get edit_admin_role_path(role)
    assert_response :success
    patch admin_user_path(users(:regular_user)), params: { user: { role: role.key } }
    assert_redirected_to admin_users_path
    sign_in_regular_user
    get artists_path
    assert_response :success
    assert_select "#workspace-bulk-actions input[type=submit][value='Bulk delete']", count: 1
    assert_select "#workspace-bulk-actions input[type=submit][value='Bulk update']", count: 0
    get new_bulk_actions_artists_bulk_edit_path, params: { picked_ids: artists(:metallica).id }
    assert_redirected_to root_path
    get new_bulk_actions_artists_bulk_destroy_path, params: { picked_ids: artists(:metallica).id }
    assert_response :success
    post artists_path, params: { artist: { name: "Unauthorized" } }
    assert_redirected_to root_path
    sign_in_admin
    patch admin_role_path(role), params: { role: { name: "Curator", permission_ids: [permissions(:users_manage).id] } }
    assert_response :unprocessable_entity
    assert_equal [permission.key], role.reload.permissions.pluck(:key)
    delete admin_role_path(role)
    assert_redirected_to admin_roles_path
    assert Role.exists?(role.id)
    patch admin_role_path(role), params: { role: { name: "Curator", permission_ids: [] } }
    assert_redirected_to admin_roles_path
    sign_in_regular_user
    get new_bulk_actions_artists_bulk_destroy_path, params: { picked_ids: artists(:metallica).id }
    assert_redirected_to root_path
    sign_in_admin
    patch admin_user_path(users(:regular_user)), params: { user: { role: "user" } }
    assert_difference("Role.count", -1) { delete admin_role_path(role) }
    delete admin_role_path(roles(:admin))
    assert Role.exists?(roles(:admin).id)
  end
  test "viewer grants are editable and enforced without delegating administration" do
    sign_in_admin
    viewer = roles(:user)
    permission = permissions(:artists_create)
    get edit_admin_role_path(viewer)
    assert_response :success
    assert_select "#permissions-all"
    assert_select "[data-permission-resource='artists'] input[data-permission-group-toggle]"
    assert_select "#permission_#{permissions(:artists_read).id}[checked][disabled]"
    assert_select "#permission_#{permission.id}:not([checked]):not([disabled])"
    get edit_admin_user_path(users(:regular_user))
    assert_select "[data-permission-resource='artists'] [title='artists.read']"
    patch admin_role_path(viewer), params: { role: { name: viewer.name, permission_ids: [permission.id] } }
    assert_redirected_to admin_roles_path
    assert viewer.reload.allows?("artists.create")
    sign_in_regular_user
    assert_difference("Artist.count") { post artists_path, params: { artist: { name: "Viewer grant" } } }
    get admin_users_path
    assert_redirected_to root_path
    sign_in_admin
    patch admin_role_path(viewer), params: { role: { name: viewer.name, permission_ids: [permissions(:users_manage).id] } }
    assert_response :unprocessable_entity
    assert viewer.reload.allows?("artists.create")
    patch admin_role_path(viewer), params: { role: { name: viewer.name, permission_ids: [""] } }
    assert_redirected_to admin_roles_path
    sign_in_regular_user
    assert_no_difference("Artist.count") { post artists_path, params: { artist: { name: "Revoked grant" } } }
    assert_redirected_to root_path
  end

  test "user sorting shares workspace headers and preserves search filters" do
    sign_in_admin
    get admin_users_path, params: { q: { name_or_email_cont: "example", role_eq: "user" }, mode: "table" }
    assert_response :success
    assert_select ".admin-users-table th.workspace-sortable", count: 4
    assert_select "th[aria-sort='ascending'] .workspace-sort-link .bi-arrow-up", count: 1
    assert_select "th[aria-sort='none'] .bi-arrow-down-up", count: 3
    assert_select "th[aria-sort='ascending'] a" do |links|
      query = Rack::Utils.parse_nested_query(URI.parse(links.first["href"]).query)
      assert_equal "name desc", query.dig("q", "s")
      assert_equal "example", query.dig("q", "name_or_email_cont")
      assert_equal "user", query.dig("q", "role_eq")
      assert_equal "table", query["mode"]
      assert_not query.key?("page")
      get links.first["href"]
    end
    assert_response :success
    assert_select "th[aria-sort='descending'] .bi-arrow-down", count: 1
    get admin_users_path, params: { q: { s: "email desc" } }
    assert_select "th[aria-sort='descending'] a", text: /Email/
    assert_select ".admin-users-table tbody tr:first-child td:nth-child(2)", text: users(:regular_user).email
  end

end
