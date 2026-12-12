require "test_helper"

class PaginationIconsTest < ActionDispatch::IntegrationTest
  test "all pagy navigation uses accessible SVG controls and preserves page links" do
    sign_in_admin
    Artist.insert_all!(Array.new(25) { |index| { name: "Pagination artist #{index}" } })

    %w[en vi].each do |locale|
      get admin_users_path, params: { locale: locale }
      assert_response :success
      assert_select ".pagy-bootstrap .previous.disabled a[aria-disabled='true'][aria-label] svg[aria-hidden='true']"
      assert_select ".pagy-bootstrap .next.disabled a[aria-disabled='true'][aria-label] svg[aria-hidden='true']"
      get artists_path, params: { locale: locale, q: "Pagination artist", page: 2 }
      assert_response :success
      assert_select ".pagy-bootstrap .previous a[href][aria-label] svg[aria-hidden='true']"
      assert_select ".pagy-bootstrap .next a[href][aria-label] svg[aria-hidden='true']"
      assert_select ".pagy-bootstrap .active [aria-current='page']", text: "2"
      get audit_events_path, params: { locale: locale }
      assert_response :success
      assert_select ".pagy-bootstrap .previous svg"
      assert_select ".pagy-bootstrap .next svg"
    end
  end

  test "pagination retains filters and page size when redirecting an overflow page" do
    sign_in_admin
    Artist.insert_all!(Array.new(25) { |index| { name: "Overflow artist #{index}" } })

    query = { locale: "vi", q: "Overflow artist", mode: "table", per_page: 15 }
    get artists_path, params: query.merge(page: 99)
    assert_response :redirect
    redirected_query = Rack::Utils.parse_nested_query(URI.parse(response.location).query)
    assert_equal query.stringify_keys.transform_values(&:to_s).merge("page" => "2"), redirected_query
    follow_redirect!
    assert_response :success
    assert_select ".pagy-bootstrap .active [aria-current='page']", text: "2"
    assert_select ".workspace-table tbody tr", count: 10
    assert_select ".pagy-bootstrap .previous a[aria-label='Trang trước'] svg[aria-hidden='true']"
  end
end
