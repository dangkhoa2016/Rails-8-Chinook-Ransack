require_relative "../../../support/bulk_action_requests"

class BulkActions::InvoiceLines::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes selected lines without deleting their invoices or tracks" do
    selected = [invoice_lines(:line_one), invoice_lines(:line_three)]

    assert_no_difference(["Invoice.count", "Track.count"]) do
      assert_bulk_deleted bulk_actions_invoice_lines_bulk_destroy_index_path, *selected
    end

    assert InvoiceLine.exists?(invoice_lines(:line_two).id)
  end

  test "rejects a deletion when no selected invoice lines exist" do
    missing = InvoiceLine.maximum(:id) + 1

    assert_no_difference(["InvoiceLine.count", "AuditEvent.count"]) do
      post bulk_actions_invoice_lines_bulk_destroy_index_path, params: { picked_ids: "invalid,#{missing}" }
    end
    assert_response :unprocessable_entity
    assert_select "[role='alert']", text: /#{Regexp.escape(I18n.t("workspace.no_selection"))}/
  end
end
