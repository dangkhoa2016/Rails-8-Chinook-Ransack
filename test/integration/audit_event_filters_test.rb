require "test_helper"

class AuditEventFiltersTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_admin
    AuditEvent.delete_all # Isolate timestamp and filter fixtures from authentication events.
    @actor = users(:regular_user)
    @admin = users(:admin_user)
    @start = Time.zone.local(2026, 6, 10)
    @finish = @start + 2.days
    @first = event(@actor, @start, 101)
    @last = event(@actor, @finish - 1.second, 102)
    @before = event(@actor, @start - 1.second, 103)
    @after = event(@actor, @finish, 104)
    @other = event(@admin, @start, 105)
  end

  test "server filters by actor and inclusive local calendar dates" do
    assert_no_difference("AuditEvent.count") do
      get audit_events_path, params: { user_id: @actor.id, date_from: "2026-06-10", date_to: "2026-06-11" }
    end
    assert_response :success
    assert_select "tbody tr", 2
    assert_select "tbody tr", text: /#102/
    assert_select "tbody tr", text: /#101/
    [103, 104, 105].each { |id| assert_select "tbody tr", text: /##{id}/, count: 0 }
    assert_select "select[name=user_id] option[selected][value=?]", @actor.id.to_s
    assert_select "input[name=date_from][value='2026-06-10T00:00:00']"
    assert_select "input[name=date_to][value='2026-06-11T23:59:59']"
  end

  test "timestamp range includes the entire final second and excludes adjacent seconds" do
    at = @start + 12.hours + 34.minutes + 56.seconds
    event(@actor, at - 0.001, 110)
    event(@actor, at, 111)
    event(@actor, at + 0.999, 112)
    event(@actor, at + 1.second, 113)
    filters = { user_id: @actor.id, event_action: "update",
      date_from: "2026-06-10T12:34:56", date_to: "2026-06-10T12:34:56" }
    get audit_events_path, params: filters
    assert_response :success
    assert_select "tbody tr", 2
    assert_select "tbody tr", text: /#111/
    assert_select "tbody tr", text: /#112/
    assert_select "tbody time", text: "2026-06-10 12:34:56", count: 2
    assert_select "input[type=datetime-local][step='1']", 2
    get audit_events_path, params: { date_from: "2026-06-10T12:35", date_to: "2026-06-10T12:34:59" }
    assert_select "tbody tr", 0
    assert_select "[role=alert]", text: /timestamp range/
  end

  test "malformed timestamps are rejected without broadening results" do
    %w[2026-06-10T24:00:00 2026-06-10T12:60:00 2026-06-10T12:34:60 2026-02-30T12:00:00].each do |value|
      get audit_events_path, params: { date_from: value }
      assert_response :success
      assert_select "tbody tr", 0
      assert_select "[role=alert]", text: /timestamp range/
    end
  end

  test "action filters independently and combines with actor and dates" do
    event(@actor, @start, 106).update!(action: "destroy")
    event(@admin, @start, 107).update!(action: "destroy")
    event(@actor, @finish, 108).update!(action: "destroy")

    get audit_events_path, params: { event_action: "destroy" }
    assert_response :success
    assert_select "tbody tr", 3
    get audit_events_path, params: { event_action: "destroy", user_id: @actor.id,
      date_from: "2026-06-10", date_to: "2026-06-11" }
    assert_response :success
    assert_select "tbody tr", 1
    assert_select "tbody tr", text: /#106/
    assert_select "select[name=event_action] option[selected][value=destroy]", text: "Deleted"
    assert_select "select[name=event_action] option[value='']", text: "All actions"
  end

  test "user and each open date boundary work independently" do
    get audit_events_path, params: { user_id: @actor.id }
    assert_select "tbody tr", 4
    get audit_events_path, params: { date_from: "2026-06-11" }
    assert_select "tbody tr", 2
    get audit_events_path, params: { date_to: "2026-06-10" }
    assert_select "tbody tr", 3
  end

  test "invalid dates and malformed user input do not broaden results" do
    [{ date_from: "2026-02-30" }, { date_from: "2026-06-12", date_to: "2026-06-10" },
      { user_id: ["1"] }, { user_id: "invalid" }, { event_action: ["update"] }, { event_action: "invalid" }].each do |filters|
      get audit_events_path, params: filters
      assert_response :success
      assert_select "tbody tr", 0
      assert_select "[role=alert]", text: /valid user, action and timestamp range/
    end
  end

  test "pagination retains server filters and reset clears them" do
    12.times { |i| event(@actor, @start + i.minutes, 200 + i) }
    filters = { user_id: @actor.id, event_action: "update",
      date_from: "2026-06-10T00:00:00", date_to: "2026-06-11T23:59:59" }
    get audit_events_path, params: filters
    assert_select "tbody tr", 10
    link = css_select("a[href]").find do |node|
      query = URI.decode_www_form(URI.parse(node["href"]).query.to_s).to_h
      query["page"] == "2" && filters.all? { |key, value| query[key.to_s] == value.to_s }
    end
    assert link
    get link["href"]
    assert_response :success
    assert_select "tbody tr", 4
    assert_select "a[href=?]", audit_events_path, text: "Clear filters"
  end

  test "empty filtered result and Vietnamese controls are localized" do
    get audit_events_path, params: { date_from: "2026-07-01", date_to: "2026-07-02", locale: "vi" }
    assert_response :success
    assert_select "tbody tr", 0
    assert_includes response.body, "Không có hoạt động nào phù hợp với bộ lọc."
    assert_select "label", text: "Từ thời điểm"
    assert_select "label", text: "Đến thời điểm"
    assert_select "select[name=event_action] option[value=update]", text: "Đã cập nhật"
    assert_select "select[name=event_action] option[value='']", text: "Tất cả thao tác"
  end

  test "audit table has localized responsive labels without duplicating events" do
    %w[en vi].each do |locale|
      get audit_events_path, params: { locale: locale }
      assert_select "table.workspace-audit-table[role=table] tbody tr", 5
      assert_select "tbody td[data-label]", 25
      assert_select ".workspace-audit-time time[datetime]", 5
      assert_select ".workspace-audit-fields[data-label=?]", I18n.t("workspace.audit.fields", locale: locale), count: 5
    end
  end

  test "regular accounts cannot use the filtered audit endpoint" do
    sign_in_regular_user
    get audit_events_path, params: { user_id: @actor.id }
    assert_redirected_to root_path
  end

  private

  def event(actor, at, id)
    AuditEvent.create!(user: actor, action: "update", resource_type: "Artist", resource_id: id,
      changed_fields: [], created_at: at, updated_at: at)
  end
end
