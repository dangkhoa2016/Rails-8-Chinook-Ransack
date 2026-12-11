require "test_helper"

class DependencyBulkDeleteTest < ActionDispatch::IntegrationTest
  setup { sign_in_admin }

  test "preview and explicit confirmation delete customer invoices and lines atomically" do
    customer = customers(:john_doe)
    path = bulk_actions_customers_bulk_destroy_index_path
    get new_bulk_actions_customers_bulk_destroy_path, params: { picked_ids: customer.id }
    assert_response :success
    assert_select "input[name=confirm_dependencies][required]"
    assert_select "input[type=submit][disabled]"
    assert_select "tfoot td", text: "4"
    token = css_select("input[name=deletion_token]").first["value"]

    assert_no_difference(["Customer.count", "Invoice.count", "InvoiceLine.count", "AuditEvent.count"]) do
      post path, params: { picked_ids: customer.id, deletion_token: token }
    end
    assert_response :unprocessable_entity

    assert_difference({ "Customer.count" => -1, "Invoice.count" => -1, "InvoiceLine.count" => -2, "AuditEvent.count" => 4 }) do
      assert_no_difference(["Track.count", "PlaylistTrack.count"]) do
        post path, params: { picked_ids: customer.id, deletion_token: token, confirm_dependencies: "1" }
      end
    end
    assert_response :success
    assert_select "[data-bulk-result-success]", text: /4/
  end

  test "missing or tampered confirmation cannot delete dependent records" do
    customer = customers(:john_doe)
    path = bulk_actions_customers_bulk_destroy_index_path

    [nil, "invalid-token"].each do |token|
      assert_no_difference(["Customer.count", "Invoice.count", "InvoiceLine.count", "AuditEvent.count"]) do
        post path, params: { picked_ids: customer.id, deletion_token: token, confirm_dependencies: "1" }
      end
      assert_response :unprocessable_entity
    end
  end

  test "Vietnamese preview shows localized dependency warning" do
    get new_bulk_actions_customers_bulk_destroy_path, params: { picked_ids: customers(:john_doe).id, locale: "vi" }
    assert_response :success
    assert_includes response.body, "Phát hiện bản ghi liên quan"
    assert_select "tfoot td", text: "4"
  end

  test "changed related ids invalidate the confirmed plan even at the same count" do
    invoice = invoices(:invoice_one)
    get new_bulk_actions_invoices_bulk_destroy_path, params: { picked_ids: invoice.id }
    token = css_select("input[name=deletion_token]").first["value"]
    old = invoice.invoice_lines.first
    attrs = old.attributes.except("id", "created_at", "updated_at")
    old.destroy!
    InvoiceLine.create!(attrs)
    assert_no_difference(["Invoice.count", "InvoiceLine.count", "AuditEvent.count"]) do
      post bulk_actions_invoices_bulk_destroy_index_path, params: {
        picked_ids: invoice.id, deletion_token: token, confirm_dependencies: "1"
      }
    end
    assert_response :unprocessable_entity
    assert_includes response.body, "Review and confirm again"
  end

  test "related resource permissions are required for cascade" do
    roles(:user).permissions << permissions(:customers_bulk_destroy)
    sign_in_regular_user
    customer = customers(:john_doe)
    get new_bulk_actions_customers_bulk_destroy_path, params: { picked_ids: customer.id }
    assert_response :success
    assert_no_match(/name="deletion_token"/, response.body)
    assert_no_difference(["Customer.count", "Invoice.count", "InvoiceLine.count", "AuditEvent.count"]) do
      post bulk_actions_customers_bulk_destroy_index_path, params: { picked_ids: customer.id, confirm_dependencies: "1" }
    end
    assert_response :unprocessable_entity
    assert_includes response.body, "You do not have permission"
  end

  test "employee manager with subordinates cannot be deleted without reassignment" do
    manager = employees(:general_manager)
    get new_bulk_actions_employees_bulk_destroy_path, params: { picked_ids: manager.id }
    assert_response :success
    assert_includes response.body, "Reassign related"
    assert_no_difference(["Employee.count", "Customer.count"]) do
      post bulk_actions_employees_bulk_destroy_index_path, params: { picked_ids: manager.id }
    end
    assert_response :unprocessable_entity
  end

  test "single delete blocks related records without cascading" do
    customer = customers(:john_doe)
    assert_no_difference(["Customer.count", "Invoice.count", "InvoiceLine.count"]) do
      delete customer_path(customer)
    end
    assert_redirected_to customer_path(customer)
    assert_match(/dependent records/, flash[:alert])
  end

  test "artist deletion plan includes only owned descendants" do
    artist = artists(:metallica)
    plan = BulkActions::DeletionPlan.new(Artist, [artist])
    assert_equal artist.albums.ids.sort, plan.groups.fetch(Album)
    assert_equal artist.tracks.ids.uniq.sort, plan.groups.fetch(Track)
    assert_equal artist.invoice_lines.ids.uniq.sort, plan.groups.fetch(InvoiceLine)
    assert_equal artist.playlist_tracks.ids.uniq.sort, plan.groups.fetch(PlaylistTrack)
    assert_empty plan.groups.keys & [Customer, Invoice, Genre, Playlist, MediaType]
  end

  test "single employee deletion requires reassignment" do
    manager = employees(:general_manager)
    assert_no_difference(["Employee.count", "Customer.count", "AuditEvent.count"]) { delete employee_path(manager) }
    assert_redirected_to employee_path(manager)
    assert_match(/Reassign related/, flash[:alert])
  end

  test "single deletion failure returns friendly HTML and JSON without mutation" do
    artist = Artist.create!(name: "Deletion rejected")
    rejected_id = artist.id
    reject = -> { throw :abort if id == rejected_id }
    Artist.set_callback(:destroy, :before, reject)
    assert_no_difference(["Artist.count", "AuditEvent.count"]) do
      delete artist_path(artist)
      assert_redirected_to artist_path(artist)
      assert_match(/No changes were saved/, flash[:alert])
      delete artist_path(artist, format: :json)
      assert_response :unprocessable_entity
      assert_match(/No changes were saved/, response.parsed_body.fetch("error"))
    end
    assert Artist.exists?(artist.id)
  ensure
    Artist.skip_callback(:destroy, :before, reject) if reject
  end

  test "partially missing bulk selection cannot delete remaining records" do
    artist = Artist.create!(name: "Keep selected artist")
    ids = [artist.id, Artist.maximum(:id) + 1].join(",")
    assert_no_difference(["Artist.count", "AuditEvent.count"]) do
      post bulk_actions_artists_bulk_destroy_index_path, params: { picked_ids: ids }
    end
    assert_response :unprocessable_entity
    assert_includes response.body, "Review and confirm again"
    assert Artist.exists?(artist.id)
  end

  test "bulk failure rolls back earlier deletions and audit events" do
    first = Artist.create!(name: "First selected")
    second = Artist.create!(name: "Second selected")
    rejected_id = second.id
    reject = -> { throw :abort if id == rejected_id }
    Artist.set_callback(:destroy, :before, reject)
    assert_no_difference(["Artist.count", "AuditEvent.count"]) do
      post bulk_actions_artists_bulk_destroy_index_path, params: { picked_ids: [first.id, second.id].join(",") }
    end
    assert_response :unprocessable_entity
    assert_includes response.body, "No changes were saved"
    assert Artist.exists?(first.id)
    assert Artist.exists?(second.id)
  ensure
    Artist.skip_callback(:destroy, :before, reject) if reject
  end
end
