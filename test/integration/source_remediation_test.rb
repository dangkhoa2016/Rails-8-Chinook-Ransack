require "test_helper"
require "csv"

class SourceRemediationTest < ActionDispatch::IntegrationTest
  setup { sign_in_admin }

  test "stale bulk edit rejects entire selection" do
    keep = albums(:black_album)
    removed = Album.create!(artist: artists(:metallica), title: "Temporary")
    ids = [keep.id, removed.id].join(",")
    get new_bulk_actions_albums_bulk_edit_path, params: { picked_ids: ids }
    assert_response :success
    removed.destroy!
    assert_no_difference("AuditEvent.where(action: 'update').count") do
      post bulk_actions_albums_bulk_edit_index_path, params: { picked_ids: ids, album: { title: "Changed" } }
      assert_response :unprocessable_entity
    end
    assert_equal "Black Album", keep.reload.title
  end

  test "zero track ranges agree between list and CSV" do
    empty = playlists(:empty_playlist)
    get playlists_path, params: { number_of_tracks_between: "0,0" }
    assert_response :success
    assert_select ".workspace-results", text: /Empty Playlist/
    get playlists_path, params: { number_of_tracks_between: "0,0", export: "csv" }
    assert_equal [empty.id], (CSV.parse(response.body, headers: true).map { |row| row["id"].to_i })
  end

  test "deleted manager cannot be assigned" do
    manager = Employee.create!(first_name: "Temp", last_name: "Manager", address: "1 St")
    manager.destroy!
    employee = employees(:sales_agent)
    previous = employee.reports_to
    patch employee_path(employee), params: { employee: { reports_to: manager.id } }
    assert_response :unprocessable_entity
    assert_equal previous, employee.reload.reports_to
  end

  test "bulk deletion of a manager and selected subordinate keeps references valid" do
    manager = Employee.create!(first_name: "Group", last_name: "Manager", address: "1 St")
    staff = Employee.create!(first_name: "Group", last_name: "Staff", address: "1 St", reporting_to: manager)
    assert_difference("Employee.count", -2) do
      post bulk_actions_employees_bulk_destroy_index_path, params: { picked_ids: [manager.id, staff.id].join(",") }
      assert_response :success
    end
    assert_empty Employee.connection.select_all("PRAGMA foreign_key_check").to_a
  end

  test "bulk edit without a selection or with more than fifty IDs is rejected" do
    [[], (1..51).to_a].each do |ids|
      assert_no_difference("AuditEvent.count") do
        post bulk_actions_albums_bulk_edit_index_path, params: { picked_ids: ids.join(","), album: { title: "Changed" } }
        assert_response :unprocessable_entity
      end
    end
  end

  test "lookup limit and encoded label do not overwrite list preference" do
    genre = Genre.create!(name: "R&B/Soul + <Text>")
    get albums_path, params: { per_page: 50 }
    get json_list_for_select_element_genres_path, params: { per_page: 10, keyword: "R&B/Soul +" }
    assert_response :success
    assert_equal [{ "value" => genre.id, "label" => genre.name }], response.parsed_body
    get albums_path
    assert_select "#workspace-per-page option[selected][value='50']"
  end

  test "lookup pages and limits have distinct cache identities" do
    12.times { |i| Genre.create!(name: "Lookup sample #{i}") }
    path = json_list_for_select_element_genres_path
    get path, params: { keyword: "Lookup sample", per_page: 10, page: 1 }
    assert_response :success
    first_ids = response.parsed_body.pluck("value")
    assert_equal 10, first_ids.size
    first_etag = response.headers["ETag"]
    get path, params: { keyword: "Lookup sample", per_page: 10, page: 2 }, headers: { "If-None-Match" => first_etag }
    assert_response :success
    assert_equal 2, response.parsed_body.size
    assert_empty first_ids & response.parsed_body.pluck("value")
    get path, params: { keyword: "Lookup sample", per_page: "50junk" }
    assert_equal 10, response.parsed_body.size
  end

  test "explicit filter redirects to a clean URL and reads do not audit" do
    12.times { |i| Album.create!(title: "Filter sample #{i}", artist: artists(:metallica)) }
    events = AuditEvent.where(action: "filter", resource_type: "Album")
    params = { q: "Filter sample", per_page: 10 }
    assert_difference(-> { events.count }, 1) do
      get albums_path, params: params.merge(apply: "1")
      assert_response :redirect
      assert_not_includes response.location, "apply="
      follow_redirect!
      assert_response :success
    end
    page_two = css_select("a[href*='page=2']").first["href"]
    assert_not_includes page_two, "apply="
    assert_no_difference(-> { events.count }) do
      get page_two
      assert_response :success
      get albums_path, params: params.merge(sort: "title")
      get albums_path, params: params
    end
    assert_difference(-> { AuditEvent.where(action: "export", resource_type: "Album").count }, 1) do
      get albums_path, params: params.merge(export: "csv")
      assert_response :success
    end
  end

  test "late foreign key conflicts return a friendly validation failure" do
    employee = employees(:sales_agent)
    id = employee.id
    previous = employee.title
    reject = -> { raise ActiveRecord::InvalidForeignKey, "simulated late conflict" if id == self.id }
    Employee.set_callback(:save, :before, reject)
    patch employee_path(employee), params: { employee: { title: "Changed" } }
    assert_response :unprocessable_entity
    assert_equal previous, employee.reload.title
    post bulk_actions_employees_bulk_edit_index_path, params: { picked_ids: employee.id, employee: { title: "Changed" } }
    assert_response :unprocessable_entity
    assert_equal previous, employee.reload.title
    assert_no_match(/simulated late conflict/, response.body)
  ensure
    Employee.skip_callback(:save, :before, reject) if reject
  end

  test "registrations count recorded events and preserve deleted user history" do
    user = users(:regular_user)
    AuditEvent.create!(user: user, action: "register", resource_type: "User", resource_id: user.id)
    filters = Reports::Filters.new({ group_by: "day" }, :administration)
    result = Reports::Query.new(:administration, filters)
    section = result.sections.find { |item| item.key == :user_registrations }
    assert_equal 1, section.rows.sum(&:last)
    detail, = result.row_detail(section, result.row_key(section, 0))
    assert_equal 1, detail.rows.size
    user.destroy!
    result = Reports::Query.new(:administration, filters)
    section = result.sections.find { |item| item.key == :user_registrations }
    assert_equal 1, section.rows.sum(&:last)
  end

  test "registration CSV and drill-down use the recorded period, not account creation" do
    date = "2024-01-15"
    account = users(:regular_user)
    AuditEvent.create!(user: account, action: "register", resource_type: "User", resource_id: account.id,
      created_at: Time.utc(2024, 1, 15))
    AuditEvent.create!(user: account, action: "register", resource_type: "User", resource_id: account.id,
      created_at: Time.utc(2024, 1, 16))
    admin = users(:admin_user)
    admin.update_columns(created_at: Time.utc(2024, 1, 15, 12))
    AuditEvent.create!(user: admin, action: "create", resource_type: "User", resource_id: admin.id,
      created_at: Time.utc(2024, 1, 15, 12))
    filters = { range: "custom", from: date, to: date, group_by: "day", locale: "en" }
    get report_path(report: :administration), params: filters
    assert_response :success
    assert_select "#report-table-user_registrations tbody tr", count: 1
    link = css_select("#report-table-user_registrations tbody a").first
    assert link
    get link["href"]
    assert_response :success
    assert_select "tbody tr", count: 1
    get report_path(report: :administration, format: :csv), params: filters
    assert_response :success
    rows = CSV.parse(response.body)
    offset = rows.index([I18n.t("reports.sections.user_registrations", locale: :en)])
    assert offset
    assert_equal [date, "1"], rows.fetch(offset + 2)
    assert_empty rows.fetch(offset + 3)
  end

end
