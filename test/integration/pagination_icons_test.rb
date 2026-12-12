require "test_helper"

class PaginationIconsTest < ActionDispatch::IntegrationTest
  test "all pagy navigation uses accessible SVG controls and preserves page links" do
    sign_in_admin
    Artist.insert_all!(Array.new(25) { |index| { name: "Pagination artist #{index}" } })

    %w[en vi].each do |locale|
      get admin_users_path, params: { locale: locale }
      assert_response :success
      assert_select ".pagy-bootstrap .prev.disabled a[aria-disabled='true'][aria-label] svg[aria-hidden='true']"
      assert_select ".pagy-bootstrap .next.disabled a[aria-disabled='true'][aria-label] svg[aria-hidden='true']"
      get artists_path, params: { locale: locale, q: "Pagination artist", page: 2 }
      assert_response :success
      assert_select ".pagy-bootstrap .prev a[href][aria-label] svg[aria-hidden='true']"
      assert_select ".pagy-bootstrap .next a[href][aria-label] svg[aria-hidden='true']"
      assert_select ".pagy-bootstrap .active [aria-current='page']", text: "2"
      get audit_events_path, params: { locale: locale }
      assert_response :success
      assert_select ".pagy-bootstrap .prev svg"
      assert_select ".pagy-bootstrap .next svg"
    end
  end
end
