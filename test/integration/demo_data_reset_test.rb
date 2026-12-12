require "test_helper"

class DemoDataResetTest < ActionDispatch::IntegrationTest
  setup do
    @previous_reset = ENV["CHINOOK_DEMO_RESET"]
  end

  teardown do
    ENV["CHINOOK_DEMO_RESET"] = @previous_reset
  end

  test "current record counts render an accessible table with localized totals" do
    ENV["CHINOOK_DEMO_RESET"] = "1"
    sign_in_admin
    counts = WorkspaceCatalog.models.transform_values(&:count)

    %w[en vi].each do |locale|
      I18n.with_locale(locale) do
        get admin_demo_data_path, params: { locale: locale }
        assert_response :success
        assert_select "table[aria-labelledby='demo-current-counts']" do
          assert_select "thead th[scope=col]", 2
          assert_select "tbody tr", counts.size
          assert_select "tbody th[scope=row]", counts.size
          assert_select "tbody td.text-end" do |cells|
            assert_equal counts.values.map { |count| ActiveSupport::NumberHelper.number_to_delimited(count) }, cells.map(&:text)
          end
          assert_select "tfoot td", text: ActiveSupport::NumberHelper.number_to_delimited(counts.values.sum)
        end
      end
    end

    assert_equal counts, WorkspaceCatalog.models.transform_values(&:count)
  end

  test "reset is disabled by default and denied to regular users" do
    ENV.delete("CHINOOK_DEMO_RESET")
    sign_in_admin
    get admin_demo_data_path
    assert_redirected_to root_path
    post admin_demo_data_path
    assert_redirected_to root_path
    ENV["CHINOOK_DEMO_RESET"] = "1"
    sign_in_regular_user
    post admin_demo_data_path
    assert_redirected_to root_path
    assert_raises(Pundit::NotAuthorizedError) { DemoDataReset.call(actor: users(:regular_user)) }
  end

  test "a failed reset rolls back earlier deletes and does not record a successful reset" do
    ENV["CHINOOK_DEMO_RESET"] = "1"
    sign_in_admin
    connection = ApplicationRecord.connection
    before = WorkspaceCatalog.models.transform_values(&:count)
    audit_before = AuditEvent.count
    connection.execute("CREATE TEMP TRIGGER reject_demo_reset BEFORE DELETE ON tracks BEGIN SELECT RAISE(ABORT, 'reset test'); END")
    post admin_demo_data_path
    assert_redirected_to admin_demo_data_path
    assert_equal before, WorkspaceCatalog.models.transform_values(&:count)
    assert_equal audit_before, AuditEvent.count
  ensure
    connection&.execute("DROP TRIGGER IF EXISTS reject_demo_reset")
  end

  test "reset restores seed values and relationships and preserves administration data" do
    ENV["CHINOOK_DEMO_RESET"] = "1"
    sign_in_admin
    admin = users(:admin_user)
    admin.saved_views.create!(name: "Keep", resource: "albums", query_string: "q=Rock")
    Artist.create!(name: "Temporary test artist")
    roles_before = Role.count
    grants_before = RolePermission.count
    users_before = User.count
    saved_before = SavedView.count
    audit_before = AuditEvent.count
    get admin_demo_data_path, params: { locale: "vi" }
    assert_response :success
    assert_select "form[data-turbo-confirm]"
    post admin_demo_data_path
    assert_redirected_to admin_demo_data_path
    assert_equal [275,347,3503,25,5,18,8715,59,8,412,2240],
      [Artist,Album,Track,Genre,MediaType,Playlist,PlaylistTrack,Customer,Employee,Invoice,InvoiceLine].map(&:count)
    assert_equal "AC/DC", Artist.find(1).name
    assert_not Artist.exists?(name: "Temporary test artist")
    assert_equal roles_before, Role.count
    assert_equal grants_before, RolePermission.count
    assert_equal users_before, User.count
    assert_equal saved_before, SavedView.count
    assert_equal audit_before + 1, AuditEvent.count
    assert_equal "reset", AuditEvent.last.action
    assert_empty ApplicationRecord.connection.select_all("PRAGMA foreign_key_check")
    assert_equal 3503, ApplicationRecord.connection.select_value("SELECT count(*) FROM track_names_fts")
    assert_operator ApplicationRecord.connection.select_value("SELECT count(*) FROM track_names_fts WHERE track_names_fts MATCH 'Sandman'"), :>, 0
    Artist.find(1).update!(name: "Changed")
    PlaylistTrack.where(playlist_id: 18).delete_all
    Playlist.find(18).delete
    post admin_demo_data_path
    assert_redirected_to admin_demo_data_path
    assert_equal "AC/DC", Artist.find(1).name
    assert_equal 18, Playlist.count
  end
end
