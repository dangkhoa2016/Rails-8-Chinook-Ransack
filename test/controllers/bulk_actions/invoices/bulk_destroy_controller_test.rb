require_relative "../../../support/bulk_action_requests"

class BulkActions::Invoices::BulkDestroyControllerTest < BulkActionRequestTest
  test "deletes an invoice without lines and keeps its customer" do
    invoice = invoices(:invoice_one).dup
    invoice.save!

    assert_no_difference("Customer.count") do
      assert_bulk_deleted bulk_actions_invoices_bulk_destroy_index_path, invoice
    end

    assert Invoice.exists?(invoices(:invoice_one).id)
  end

  test "retains an invoice that still has invoice lines" do
    invoice = invoices(:invoice_one)

    assert_no_difference(["Invoice.count", "InvoiceLine.count", "AuditEvent.count"]) do
      submit_bulk_delete bulk_actions_invoices_bulk_destroy_index_path, invoice
    end
    assert_response :unprocessable_entity
    assert Invoice.exists?(invoice.id)
    assert_equal invoice.id, invoice_lines(:line_one).reload.invoice_id
  end
end
